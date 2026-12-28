-- Lists targeting and pet commands. WoW has no action for these that fits on a bar, so each is a macro. The buttons
-- show the names, and cut off long ones. The options show the labels.
local _, ns = ...

-- The first four are the defaults for the top, right, bottom and left button. The pet icons are those of WoW's pet bar,
-- and the others are our own pictures.
local OURS, WOWS = "Interface\\AddOns\\GamepadAutoBars\\Commands\\", "Interface\\Icons\\"
local COMMANDS = {
	-- WoW numbers the party without you.
	{ name = "Party 1", label = "Target party 1", icon = OURS .. "Party1", text = "/target party1" },
	-- Selects the target of your target.
	{ name = "Assist", label = "Assist (target's target)", icon = OURS .. "Assist", text = "/assist" },
	{ name = "Self", label = "Target self", icon = OURS .. "Self", text = "/target player" },
	{ name = "Last Target", label = "Target last target", icon = OURS .. "LastTarget", text = "/targetlasttarget" },
	-- Follows the player you have selected.
	{ name = "Follow", label = "Follow target", icon = OURS .. "Follow", text = "/follow" },
	{ name = "Party 2", label = "Target party 2", icon = OURS .. "Party2", text = "/target party2" },
	{ name = "Party 3", label = "Target party 3", icon = OURS .. "Party3", text = "/target party3" },
	{ name = "Party 4", label = "Target party 4", icon = OURS .. "Party4", text = "/target party4" },
	{ name = "Set Focus", label = "Set focus", icon = OURS .. "SetFocus", text = "/focus" },
	{ name = "To Focus", label = "Target focus", icon = OURS .. "ToFocus", text = "/target focus" },
	{ name = "Next Enemy", label = "Target next enemy", icon = OURS .. "NextEnemy", text = "/targetenemy" },
	{ name = "Previous Enemy", label = "Target previous enemy", icon = OURS .. "PreviousEnemy", text = "/targetenemy 1" },
	{ name = "Attack", label = "Attack target", icon = OURS .. "Attack", text = "/startattack" },
}
local PET_COMMANDS = {
	{ name = "Pet Follow", label = "Pet follow", icon = WOWS .. "Ability_Tracking", text = "/petfollow" },
	{ name = "Pet Assist", label = "Pet assist", icon = WOWS .. "Ability_Hunter_Pet_Assist", text = "/petassist" },
	{ name = "Pet Stay", label = "Pet stay", icon = WOWS .. "Spell_Nature_TimeStop", text = "/petstay" },
	{ name = "Pet Attack", label = "Pet attack", icon = WOWS .. "Ability_GhoulFrenzy", text = "/petattack" },
	{ name = "Pet Passive", label = "Pet passive", icon = WOWS .. "Ability_Seal", text = "/petpassive" },
	{ name = "Pet Defensive", label = "Pet defensive", icon = WOWS .. "Ability_Defend", text = "/petdefensive" },
}
ns.COMMAND_PLACES = 4
local PET_CLASSES = { HUNTER = true, WARLOCK = true }
local LOADING_SECONDS = 5
local QUESTION_MARK = 134400

local areMacrosLoaded, isWaiting, isFullReported

-- WoW finds a new picture only when it starts. Until then the macro has a question mark.
local function GetWanted(command)
	return { icon = GetFileIDFromPath(command.icon) or QUESTION_MARK, text = command.text }
end

-- WoW numbers the pictures of add-ons below zero, and not the same way each time it starts. Such a number, or none, is
-- not an icon that the user chose.
local function IsPictureLost(icon)
	return not icon or icon <= 0 or icon == QUESTION_MARK
end

-- Brings an existing macro up to date, unless it differs from what the add-on last gave it: then the user edited it.
local function Refresh(command)
	local made, wanted = GamepadAutoBarsDB.macros, GetWanted(command)
	local last = made[command.name] or { text = command.text } -- Another computer has no record of it
	local _, icon, text = GetMacroInfo(command.name)
	text = strtrim(text) -- WoW ends the text with a line break.
	local isUnedited = text == last.text and (icon == last.icon or IsPictureLost(icon))
	if isUnedited and (icon ~= wanted.icon or text ~= wanted.text) then
		EditMacro(GetMacroIndexByName(command.name), nil, wanted.icon, wanted.text)
		made[command.name] = wanted
	elseif icon == wanted.icon and text == wanted.text then
		made[command.name] = wanted
	end
end

-- Returns false when the account has no room for another macro.
local function Create(command)
	if GetNumMacros() >= Constants.MacroConsts.MAX_ACCOUNT_MACROS then
		if not isFullReported then
			isFullReported = true
			ns.Say("your macro list is full, so some commands stay empty. Delete a general macro, then enter /reload.")
		end
		return false
	end
	local wanted = GetWanted(command)
	CreateMacro(command.name, wanted.icon, wanted.text)
	GamepadAutoBarsDB.macros[command.name] = wanted
	return true
end

-- Whether WoW has had time to load the macros. If not, an update follows once it has.
function ns.AreMacrosLoaded()
	isWaiting = isWaiting or not areMacrosLoaded
	return areMacrosLoaded
end

-- Creates the command's macro or brings it up to date. Returns false without room for it, and nil while WoW may still
-- be loading the macros: one that is not there yet would be created twice.
local function Prepare(command)
	if GetMacroIndexByName(command.name) > 0 then
		Refresh(command)
		return true
	end
	if not ns.AreMacrosLoaded() then
		return nil
	end
	return Create(command)
end

-- Returns the actions for the top, right, bottom and left button, or nil while WoW may still be loading the macros.
local function GetActions(commands, chosen)
	local actions = {}
	for place = 1, ns.COMMAND_PLACES do
		local command = commands[chosen[place]]
		local isReady = command and Prepare(command)
		if command and isReady == nil then
			return nil
		end
		-- The button stays empty without a command, or when there is no room for its macro.
		actions[place] = isReady and { kind = "macro", macro = command.name } or {}
	end
	return actions
end

-- Returns the commands by name, the choices for the options, and the defaults. The name is the saved value.
local function Index(commands)
	local byName, choices, defaults = {}, {}, {}
	for index, command in ipairs(commands) do
		byName[command.name] = command
		choices[index] = { command.name, command.label }
		if index <= ns.COMMAND_PLACES then
			defaults[index] = command.name
		end
	end
	table.insert(choices, { "NONE", "None" })
	return byName, choices, defaults
end

local commandsByName, petCommandsByName
commandsByName, ns.COMMANDS, ns.DEFAULT_COMMANDS = Index(COMMANDS)
petCommandsByName, ns.PET_COMMANDS, ns.DEFAULT_PET_COMMANDS = Index(PET_COMMANDS)

function ns.GetCommands()
	return GetActions(commandsByName, GamepadAutoBarsDB.commands)
end

local function HasPetClass()
	return PET_CLASSES[select(2, UnitClass("player"))]
end

-- Whether this is the name of a command or pet command.
function ns.IsCommand(name)
	return (commandsByName[name] or petCommandsByName[name]) ~= nil
end

-- Whether the command's macro can be used now. A class without a pet gets no macros for pet commands.
function ns.PrepareCommand(name)
	if petCommandsByName[name] then
		return HasPetClass() and Prepare(petCommandsByName[name])
	end
	return Prepare(commandsByName[name])
end

-- Empty for a class without a pet.
function ns.GetPetCommands()
	if not HasPetClass() then
		return {}
	end
	return GetActions(petCommandsByName, GamepadAutoBarsDB.petCommands)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	C_Timer.After(LOADING_SECONDS, function()
		areMacrosLoaded = true
		if isWaiting then
			ns.ScheduleUpdate()
			ns.ApplyController()
		end
	end)
end)
