-- Lists targeting and pet commands. WoW has no action for these that fits on a bar, so each is a macro.
local _, ns = ...

local COMMANDS = {
	{ name = "SSM Assist", icon = "Ability_Hunter_SniperShot", text = "/assist" },
	{ name = "SSM Last Target", icon = "INV_Misc_Spyglass_03", text = "/targetlasttarget" },
	{ name = "SSM Pet Attack", icon = "Ability_GhoulFrenzy", text = "/petattack", isPet = true },
	{ name = "SSM Pet Follow", icon = "Ability_Tracking", text = "/petfollow", isPet = true },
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
function ns.GetCommands()
	local hasPet = PET_CLASSES[select(2, UnitClass("player"))]
	local actions = {}
	for _, command in ipairs(COMMANDS) do
		if hasPet or not command.isPet then
			local exists = GetMacroIndexByName(command.name) > 0
			if not exists and not areMacrosLoaded then
				isWaiting = true
				return nil
			end
			-- An empty action keeps the button of a command that has no macro.
			table.insert(actions, (exists or Create(command)) and { kind = "macro", macro = command.name } or {})
		end
	end
	return actions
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
