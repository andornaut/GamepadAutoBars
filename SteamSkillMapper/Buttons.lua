-- Binds A, Y, the back buttons and the right pad.
local _, ns = ...

-- The WoW Forever layout in Steam sends these keys. The addon cannot see the pads themselves.
ns.SELECT_KEY = "CTRL-F11"
local MODE_KEY = "CTRL-SHIFT-F12"
ns.BUTTONS = {
	{ id = "a", key = "[", name = "A without a trigger", default = "TARGETMOUSEOVER", onScreen = 4 },
	{ id = "y", key = "NUMPADMULTIPLY", name = "Y without a trigger", default = "JUMP", onScreen = 2 },
	{ id = "r4", key = "CTRL-F12", name = "R4 (upper right back button)", default = "TOGGLEWORLDMAP" },
	{ id = "l5", key = "SHIFT-F11", name = "L5 (lower left back button)", default = "TRAVEL" },
	{ id = "r5", key = "SHIFT-F12", name = "R5 (lower right back button)", default = "OPENALLBAGS" },
}
local ACTIONS = {
	{ "NONE", "None" },
	{ "TOGGLEWORLDMAP", "Map" },
	{ "OPENALLBAGS", "Bags" },
	{ "TRAVEL", "Travel" },
	{ "JUMP", "Jump" },
	{ "TARGETMOUSEOVER", "Select under the pointer" },
	{ "TOGGLECHARACTER0", "Character" },
	{ "TOGGLESPELLBOOK", "Spellbook" },
	{ "TARGETSELF", "Select yourself" },
	{ "ASSISTTARGET", "Select your target's target" },
	{ "TOGGLEAUTORUN", "Auto-run" },
}
local TARGET_MENU = { "TARGETMENU", "Target menu (WoW's own)" } -- For Y only
local TRAVEL_SPELLS = { 783, 2645 } -- Travel Form, Ghost Wolf
local LEFT_CLICK_CVAR, MODE_CVAR = "interactOnLeftClick", "InputDeviceInterfaceStyle"

local frame = CreateFrame("Frame")
local pending
local mountButton = CreateFrame("Button", "SteamSkillMapperMountButton")
mountButton:SetScript("OnClick", function()
	if IsMounted() then
		Dismount()
	else
		C_MountJournal.SummonByID(0) -- A random favorite
	end
end)

function ns.IsGamepadMode()
	return C_InputInterfaceStyle.GetCurrentStyle() == Enum.InputDeviceInterfaceType.Gamepad
end

-- Switches between Gamepad (Alpha) mode and the mouse and keyboard, as the checkbox in WoW's options does.
local modeButton = CreateFrame("Button", "SteamSkillMapperModeButton")
modeButton:SetScript("OnClick", function()
	if InCombatLockdown() then
		ns.Say("gamepad mode cannot change in combat. Try again when it ends.")
		return
	end
	local modes = Enum.InputDeviceInterfaceType
	C_CVar.SetCVar(MODE_CVAR, tostring(ns.IsGamepadMode() and modes.Mkb or modes.Gamepad))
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

-- Binds the best way to travel that the character has now.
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
	SetOverrideBinding(frame, true, key, "TOGGLEAUTORUN")
end

-- WoW reserves A and Y without a trigger and blocks addons from giving them protected actions such as jumping. The
-- Steam layout therefore sends a key along with each, and this stops WoW's own action.
local originalClicks = {}
local function SetOnScreenButton(button)
	local widget = GamepadMainActionBarFrame.PageUnit.actionBars.topBar.Right["ActionButton" .. button.onScreen]
	local icon = widget.SpecialActionIcon
	local function UpdateIcon()
		local action = SteamSkillMapperDB[button.id]
		if action == "JUMP" then
			icon:SetAtlas("gamepad-ability-icon-jump")
		elseif action == "TARGETMOUSEOVER" then
			icon:SetTexture("Interface\\Cursor\\Point")
		elseif action == TARGET_MENU[1] then
			icon:SetAtlas(UnitExists("target") and "crosshair_inspect_32" or "crosshair_unableinspect_32")
		else
			icon:SetTexture(nil)
		end
	end
	if not originalClicks[button.id] then
		originalClicks[button.id] = widget:GetScript("OnClick")
		-- WoW sets its own icon again whenever the target changes.
		local isChanging = false
		hooksecurefunc(icon, "SetAtlas", function()
			if not isChanging then
				isChanging = true
				UpdateIcon()
				isChanging = false
			end
		end)
	end
	widget:SetScript("OnClick", SteamSkillMapperDB[button.id] == TARGET_MENU[1] and originalClicks[button.id]
		or function(self, _, down) self:ApplyPressedStyle(down) end)
	UpdateIcon()
end

-- The buttons and the option below cannot change in combat, so both wait for its end.
function ns.ApplyButtons()
	if InCombatLockdown() then
		pending = true
		return
	end
	pending = nil
	ClearOverrideBindings(frame)
	SetOverrideBinding(frame, true, ns.SELECT_KEY, "TARGETMOUSEOVER")
	SetOverrideBindingClick(frame, true, MODE_KEY, modeButton:GetName())
	for _, button in ipairs(ns.BUTTONS) do
		if button.onScreen then
			SetOnScreenButton(button)
		end
		local action = SteamSkillMapperDB[button.id]
		if action == "TRAVEL" then
			BindTravel(button.key)
		elseif action ~= "NONE" and action ~= TARGET_MENU[1] then
			SetOverrideBinding(frame, true, button.key, action)
		end
	end
	-- Once per account, and after a reset of WoW's options. With the option on, the click that follows a pad press also
	-- uses the target.
	if not SteamSkillMapperDB.leftClickCleared then
		C_CVar.SetCVar(LEFT_CLICK_CVAR, "0")
		if C_CVar.GetCVar(LEFT_CLICK_CVAR) == "0" then
			SteamSkillMapperDB.leftClickCleared = true
			ns.Say("a single click now only selects. /ssm opens the options.")
		end
	end
end

function ns.GetButtonChoices(button)
	local choices = { unpack(ACTIONS) }
	if button.id == "y" then
		table.insert(choices, TARGET_MENU)
	end
	return choices
end

local function ClearLeftClickAgain()
	SteamSkillMapperDB.leftClickCleared = nil
	ns.ApplyButtons()
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		SteamSkillMapperDB = SteamSkillMapperDB or {}
		for _, button in ipairs(ns.BUTTONS) do
			SteamSkillMapperDB[button.id] = SteamSkillMapperDB[button.id] or button.default
		end
		for _, name in ipairs({ "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "NEW_MOUNT_ADDED", "PLAYER_LEVEL_UP" }) do
			frame:RegisterEvent(name)
		end
		-- WoW's Defaults button turns its option on again.
		EventRegistry:RegisterCallback("Settings.Defaulted", ClearLeftClickAgain)
		EventRegistry:RegisterCallback("Settings.CategoryDefaulted", function(_, category)
			if category:GetName() == CONTROLS_LABEL then
				ClearLeftClickAgain()
			end
		end)
	elseif event == "PLAYER_REGEN_ENABLED" and not pending then
		return
	end
	ns.ApplyButtons()
end)
