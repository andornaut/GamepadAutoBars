-- The part for the 2026 Steam Controller: binds the back buttons and holding View or Menu. Off until it is ticked in
-- the options, because it expects the keys that our Steam layout sends.
local _, ns = ...

-- Presses of the pads send this key together with a left click.
local SELECT_KEY = "CTRL-F11"
-- Holding View sends this key shortly after its own.
local SWITCH_KEY = "CTRL-SHIFT-F9"
-- Values other than NONE, TRAVEL, commands and those in CLICKS are the names of WoW's own bindings.
ns.BUTTON_ACTIONS = {
	{ "NONE", "None" },
	{ "TOGGLEWORLDMAP", "Map" },
	{ "OPENALLBAGS", "Bags" },
	{ "TRAVEL", "Travel (mount or form)" },
	{ "TOGGLECHARACTER0", "Character" },
	{ "TOGGLESPELLBOOK", "Spellbook" },
	{ "TOGGLEAUTORUN", "Auto-run" },
	{ "TOGGLEQUESTLOG", "Quest log" },
	{ "TOGGLEGROUPFINDER", "Group finder" },
	{ "TOGGLESOCIAL", "Friends" },
}
for _, choices in ipairs({ ns.COMMANDS, ns.PET_COMMANDS }) do
	for _, choice in ipairs(choices) do
		if choice[1] ~= "NONE" then
			table.insert(ns.BUTTON_ACTIONS, choice)
		end
	end
end
ns.HOLD_ACTIONS = {
	{ "EDITBARS", "Edit the gamepad bars" },
	{ "OPTIONS", "Open Gamepad Auto Bars options" },
	{ "MODE", "Switch gamepad mode" },
}
-- The addon cannot see these buttons itself. The WoW Forever layout in Steam sends these keys for them. The
-- options list the back buttons clockwise from the upper left, like the sides of the D-pad.
ns.CONTROLLER_BUTTONS = {
	{ id = "l4", key = "CTRL-SHIFT-F11", name = "L4 (upper left back button)", default = "TOGGLEAUTORUN" },
	{ id = "r4", key = "CTRL-F12", name = "R4 (upper right back button)", default = "TOGGLEWORLDMAP" },
	{ id = "r5", key = "SHIFT-F12", name = "R5 (lower right back button)", default = "OPENALLBAGS" },
	{ id = "l5", key = "SHIFT-F11", name = "L5 (lower left back button)", default = "TRAVEL" },
	{ id = "view", key = "CTRL-SHIFT-F12", name = "Hold View", default = "MODE", isHold = true },
	{ id = "menu", key = "CTRL-SHIFT-F10", name = "Hold Menu", default = "EDITBARS", isHold = true },
}
local TRAVEL_SPELLS = { 783, 2645 } -- Travel Form, Ghost Wolf
local MODE_CVAR = "InputDeviceInterfaceStyle"

local frame = CreateFrame("Frame")
local pending
local mountButton = CreateFrame("Button", "GamepadAutoBarsMountButton")
mountButton:SetScript("OnClick", function()
	if IsMounted() then
		Dismount()
	else
		C_MountJournal.SummonByID(0) -- A random favorite
	end
end)

local optionsButton = CreateFrame("Button", "GamepadAutoBarsOptionsButton")
optionsButton:SetScript("OnClick", function() ns.OpenOptions() end)

function ns.IsGamepadMode()
	return C_InputInterfaceStyle.GetCurrentStyle() == Enum.InputDeviceInterfaceType.Gamepad
end

local notice = CreateFrame("Frame", nil, UIParent)
notice:Hide()
notice:SetFrameStrata("FULLSCREEN_DIALOG")
notice:SetPoint("CENTER", 0, 120)
notice:SetSize(620, 90)
local noticeBackground = notice:CreateTexture(nil, "BACKGROUND")
noticeBackground:SetAllPoints()
noticeBackground:SetColorTexture(0, 0, 0, 0.8)
local noticeText = notice:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
noticeText:SetPoint("CENTER")

-- Switches between Gamepad (Alpha) mode and the mouse and keyboard, as the checkbox in WoW's options does. WoW then
-- reloads its interface before it can draw anything, and ignores a change that a timer makes. So the first key press
-- shows a notice, and its release or the layout's second key switches, whichever comes first.
local modeButton = CreateFrame("Button", "GamepadAutoBarsModeButton")
modeButton:RegisterForClicks("AnyDown", "AnyUp")
modeButton:SetScript("OnClick", function(_, _, isDown)
	if InCombatLockdown() then
		if isDown or notice:IsShown() then
			ns.Say("gamepad mode cannot change in combat. Try again when it ends.")
		end
		notice:Hide()
		return
	end
	local isGamepad, modes = ns.IsGamepadMode(), Enum.InputDeviceInterfaceType
	if notice:IsShown() then
		notice:Hide()
		C_CVar.SetCVar(MODE_CVAR, tostring(isGamepad and modes.Mkb or modes.Gamepad))
	elseif isDown then
		noticeText:SetText(("Switching to %s mode.\nPlease wait..."):format(
			isGamepad and "mouse and keyboard" or "gamepad"))
		notice:Show()
	end
end)

local function HasMount()
	for _, id in ipairs(C_MountJournal.GetMountIDs()) do
		-- An owned mount can need a higher level. Being indoors now does not matter.
		if select(11, C_MountJournal.GetMountInfoByID(id)) and C_MountJournal.GetMountUsabilityByID(id, false) then
			return true
		end
	end
	return false
end

-- Binds the best way to travel that the character has now, if any.
local function BindTravel(key)
	if HasMount() then
		SetOverrideBindingClick(frame, true, key, mountButton:GetName())
		return
	end
	for _, spell in ipairs(TRAVEL_SPELLS) do
		if C_SpellBook.IsSpellKnown(spell) then
			SetOverrideBindingSpell(frame, true, key, C_Spell.GetSpellName(spell))
			return
		end
	end
end

local CLICKS = {
	MODE = modeButton:GetName(),
	OPTIONS = optionsButton:GetName(),
	EDITBARS = "GamepadActionBarEditFrameEnterEditMode", -- WoW's own
}

-- Bindings cannot change in combat, so they wait for its end.
function ns.ApplyController()
	if InCombatLockdown() then
		pending = true
		return
	end
	pending = nil
	ClearOverrideBindings(frame)
	local db = GamepadAutoBarsDB
	if not db.steam then
		return
	end
	SetOverrideBinding(frame, true, SELECT_KEY, "TARGETMOUSEOVER")
	-- A tap on a pad is a left click, which also uses the target while WoW's "Interact on Left Click" is on. This makes
	-- it only select. Windows and buttons still get normal clicks.
	if ns.IsGamepadMode() then
		SetOverrideBinding(frame, true, "BUTTON1", "TARGETMOUSEOVER")
	end
	if db.view == "MODE" then
		SetOverrideBindingClick(frame, true, SWITCH_KEY, CLICKS.MODE)
	end
	for _, button in ipairs(ns.CONTROLLER_BUTTONS) do
		local action = db[button.id]
		if action == "TRAVEL" then
			BindTravel(button.key)
		elseif CLICKS[action] then
			SetOverrideBindingClick(frame, true, button.key, CLICKS[action])
		elseif ns.IsCommand(action) then
			if ns.PrepareCommand(action) then
				SetOverrideBindingMacro(frame, true, button.key, action)
			end
		elseif action ~= "NONE" then
			SetOverrideBinding(frame, true, button.key, action)
		end
	end
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		GamepadAutoBarsDB = GamepadAutoBarsDB or {}
		for _, button in ipairs(ns.CONTROLLER_BUTTONS) do
			GamepadAutoBarsDB[button.id] = GamepadAutoBarsDB[button.id] or button.default
		end
		for _, name in ipairs({ "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "NEW_MOUNT_ADDED", "PLAYER_LEVEL_UP" }) do
			frame:RegisterEvent(name)
		end
	elseif event == "PLAYER_REGEN_ENABLED" and not pending then
		return
	end
	ns.ApplyController()
end)
