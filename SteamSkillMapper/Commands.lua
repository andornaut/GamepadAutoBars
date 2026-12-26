-- Lists targeting and pet commands. WoW has no action for these that fits on a bar, so each is a macro. The names are
-- short because the buttons show them.
local _, ns = ...

-- The first four are the defaults for the top, right, bottom and left button. The pet icons are those of WoW's pet bar.
local COMMANDS = {
	-- Selects the target of your target.
	{ name = "Assist", icon = "Ability_Hisek_Aim", text = "/assist" },
	-- WoW numbers the party without you.
	{ name = "Party 1", icon = "INV_Misc_GroupLooking", text = "/target party1" },
	{ name = "Focus", icon = "Ability_Hunter_MasterMarksman", text = "/focus" },
	{ name = "Self", icon = "INV_Misc_GroupLooking", text = "/target player" },
	-- Follows the player you have selected.
	{ name = "Follow", icon = "INV_Boots_Cloth_03", text = "/follow" },
}
local PET_COMMANDS = {
	{ name = "Pet Attack", icon = "Ability_GhoulFrenzy", text = "/petattack" },
	{ name = "Pet Follow", icon = "Ability_Tracking", text = "/petfollow" },
	{ name = "Pet Passive", icon = "Ability_Seal", text = "/petpassive" },
	{ name = "Pet Stay", icon = "Spell_Nature_TimeStop", text = "/petstay" },
	{ name = "Pet Defensive", icon = "Ability_Defend", text = "/petdefensive" },
	{ name = "Pet Assist", icon = "Ability_Hunter_Pet_Assist", text = "/petassist" },
}
ns.COMMAND_PLACES = 4
local PET_CLASSES = { HUNTER = true, WARLOCK = true }
local LOADING_SECONDS = 5

local areMacrosLoaded, isWaiting, isFullReported

local function GetWanted(command)
	return { icon = GetFileIDFromPath("Interface\\Icons\\" .. command.icon), text = command.text }
end

-- Brings an existing macro up to date, unless it differs from what the addon last gave it: then the user edited it.
local function Refresh(command)
	local made, wanted = SteamSkillMapperDB.macros, GetWanted(command)
	local last = made[command.name]
	local _, icon, text = GetMacroInfo(command.name)
	text = strtrim(text) -- WoW ends the text with a line break.
	if last and icon == last.icon and text == last.text and (icon ~= wanted.icon or text ~= wanted.text) then
		EditMacro(GetMacroIndexByName(command.name), nil, command.icon, command.text)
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
	CreateMacro(command.name, command.icon, command.text)
	SteamSkillMapperDB.macros[command.name] = GetWanted(command)
	return true
end

-- Returns the actions for the top, right, bottom and left button, or nil while WoW may still be loading the macros: one
-- that is not there yet would be created twice.
local function GetActions(commands, chosen)
	local actions = {}
	for place = 1, ns.COMMAND_PLACES do
		local command = commands[chosen[place]]
		local exists = command and GetMacroIndexByName(command.name) > 0
		if command and not exists and not areMacrosLoaded then
			isWaiting = true
			return nil
		end
		if exists then
			Refresh(command)
		end
		-- The button stays empty without a command, or when there is no room for its macro.
		actions[place] = command and (exists or Create(command)) and { kind = "macro", macro = command.name } or {}
	end
	return actions
end

-- Returns the commands by name, the choices for the options, and the defaults. The name is also the saved value.
local function Index(commands)
	local byName, choices, defaults = {}, {}, {}
	for index, command in ipairs(commands) do
		byName[command.name] = command
		choices[index] = { command.name, command.name }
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
	return GetActions(commandsByName, SteamSkillMapperDB.commands)
end

-- Empty for a class without a pet.
function ns.GetPetCommands()
	if not PET_CLASSES[select(2, UnitClass("player"))] then
		return {}
	end
	return GetActions(petCommandsByName, SteamSkillMapperDB.petCommands)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	C_Timer.After(LOADING_SECONDS, function()
		areMacrosLoaded = true
		if isWaiting then
			ns.ScheduleUpdate()
		end
	end)
end)
