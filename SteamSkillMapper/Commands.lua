-- Lists targeting and pet commands. WoW has no action for these that fits on a bar, so each is a macro. The names are
-- short because the buttons show them.
local _, ns = ...

-- The most useful first, for the default order: a group of four shows only the first four. The pet icons are those of
-- WoW's pet bar.
local COMMANDS = {
	-- Selects the target of your target.
	{ name = "Assist", icon = "Ability_Hunter_Pet_Assist", text = "/assist" },
	-- WoW numbers the party without you.
	{ name = "Party 1", icon = "INV_Misc_GroupLooking", text = "/target party1" },
	{ name = "Set Focus", icon = "Ability_Hunter_MasterMarksman", text = "/focus" },
	-- Follows the player you have selected.
	{ name = "Follow", icon = "Ability_Rogue_Sprint", text = "/follow" },
	-- Last, because WoW's gamepad mode has a button for it.
	{ name = "Target Self", icon = "Spell_Holy_PowerWordShield", text = "/target player" },
}
local PET_COMMANDS = {
	{ name = "Pet Attack", icon = "Ability_GhoulFrenzy", text = "/petattack" },
	{ name = "Pet Follow", icon = "Ability_Tracking", text = "/petfollow" },
	{ name = "Pet Passive", icon = "Ability_Seal", text = "/petpassive" },
	{ name = "Pet Stay", icon = "Spell_Nature_TimeStop", text = "/petstay" },
	{ name = "Pet Defensive", icon = "Ability_Defend", text = "/petdefensive" },
	{ name = "Pet Assist", icon = "Ability_Hunter_Pet_Assist", text = "/petassist" },
}
local PET_CLASSES = { HUNTER = true, WARLOCK = true }
local LOADING_SECONDS = 5

local areMacrosLoaded, isWaiting, isFullReported

-- Returns false when the account has no room for another macro. An existing macro stays as it is, so it can be edited.
local function Create(command)
	if GetNumMacros() >= Constants.MacroConsts.MAX_ACCOUNT_MACROS then
		if not isFullReported then
			isFullReported = true
			ns.Say("your macro list is full, so some commands stay empty. Delete a general macro, then enter /reload.")
		end
		return false
	end
	CreateMacro(command.name, command.icon, command.text)
	return true
end

-- Returns nil while WoW may still be loading the macros: one that is not there yet would be created twice.
local function GetActions(commands, order)
	local actions, seen = {}, {}
	for _, name in ipairs(order) do
		local command = commands[name]
		if command and not seen[name] then
			seen[name] = true
			local exists = GetMacroIndexByName(name) > 0
			if not exists and not areMacrosLoaded then
				isWaiting = true
				return nil
			end
			-- An empty action keeps the button of a command that has no macro.
			table.insert(actions, (exists or Create(command)) and { kind = "macro", macro = name } or {})
		end
	end
	return actions
end

-- Returns the commands by name, the choices for the options, and the default order. The name is also the saved value.
local function Index(commands)
	local byName, choices, order = {}, {}, {}
	for index, command in ipairs(commands) do
		byName[command.name] = command
		choices[index] = { command.name, command.name }
		order[index] = command.name
	end
	table.insert(choices, { "NONE", "Nothing" })
	return byName, choices, order
end

local commandsByName, petCommandsByName
commandsByName, ns.COMMANDS, ns.DEFAULT_COMMAND_ORDER = Index(COMMANDS)
petCommandsByName, ns.PET_COMMANDS, ns.DEFAULT_PET_COMMAND_ORDER = Index(PET_COMMANDS)

function ns.HasPet()
	return PET_CLASSES[select(2, UnitClass("player"))] or false
end

function ns.GetCommands()
	return GetActions(commandsByName, SteamSkillMapperDB.commandOrder)
end

-- Empty for a class without a pet.
function ns.GetPetCommands()
	if not ns.HasPet() then
		return {}
	end
	return GetActions(petCommandsByName, SteamSkillMapperDB.petCommandOrder)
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
