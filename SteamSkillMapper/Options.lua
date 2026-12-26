-- The options, opened with /ssm or from WoW's addon menu. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category

-- WoW's own log of what it blocks an addon from doing, in Logs/taint.log. WoW forgets this setting on /reload, and
-- turning it on again empties the file, so only quitting keeps a record.
local LOG_CVAR = "taintLog"
local function ApplyLog()
	local level = SteamSkillMapperDB.logProblems and "2" or "0"
	if C_CVar.GetCVar(LOG_CVAR) ~= level then
		C_CVar.SetCVar(LOG_CVAR, level)
	end
end

local function CreateOptions()
	local layout
	category, layout = Settings.RegisterVerticalLayoutCategory("Steam Skill Mapper")
	local function AddSetting(id, name, db, key, default, onChange)
		local variable = "SteamSkillMapper_" .. id
		local setting = Settings.RegisterAddOnSetting(category, variable, key, db, type(default), name, default)
		Settings.SetOnValueChangedCallback(variable, onChange)
		return setting
	end
	local function AddCheckbox(key, name, onChange, tooltip)
		Settings.CreateCheckbox(category,
			AddSetting(key, name, SteamSkillMapperDB, key, ns.CHECKBOX_DEFAULTS[key], onChange), tooltip)
	end
	-- Each choice is a saved value and its label.
	local function AddDropdown(id, name, choices, db, key, default, onChange, tooltip)
		Settings.CreateDropdown(category, AddSetting(id, name, db, key, default, onChange), function()
			local container = Settings.CreateControlTextContainer()
			for _, choice in ipairs(choices) do
				container:Add(choice[1], choice[2])
			end
			return container:GetData()
		end, tooltip)
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Gamepad bars"))
	AddCheckbox("fill", "Fill the gamepad bars", ns.ScheduleUpdate,
		"Fills the buttons below with what you choose for them, in order and without gaps. If you move an action in WoW's "
		.. "gamepad bar editor, it moves on the action bar too. Untick to put back what the gamepad bars held before.")
	for _, group in ipairs(ns.GROUPS) do
		AddDropdown("source_" .. group.id, group.name, ns.SOURCES, SteamSkillMapperDB.sources, group.id, group.default,
			ns.ScheduleUpdate, "Rows with the same choice share it: the upper row takes the first four actions, the lower "
			.. "row the next four. Class means totems, forms, stances or auras. Commands means your target's target, your "
			.. "last target, the first other party member, pet attack and pet follow.")
	end
	AddCheckbox("skipTrade", "Skip trade skills on bars", ns.ScheduleUpdate,
		"Leaves out Cooking, Fishing and the like.")
	AddCheckbox("skipItems", "Skip items on bars", ns.ScheduleUpdate,
		"Leaves out potions, food and other items.")

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Consumables"))
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice", "5th choice" }) do
		AddDropdown("consumable_" .. index, name, ns.CONSUMABLE_KINDS, SteamSkillMapperDB.consumableOrder, index,
			ns.DEFAULT_CONSUMABLE_ORDER[index], ns.ScheduleUpdate,
			"The 1st choice gets a button first. What you do not choose here is not used.")
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Buttons"))
	for _, button in ipairs(ns.BUTTONS) do
		AddDropdown("button_" .. button.id, button.name, ns.GetButtonChoices(button), SteamSkillMapperDB, button.id,
			button.default, ns.ApplyButtons, "Travel is your mount, else Travel Form or Ghost Wolf, else auto-run.")
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Problems"))
	AddCheckbox("logProblems", "Record blocked actions", ApplyLog,
		"Helps to find out why WoW says that this addon was blocked. To keep the "
			.. "record, quit WoW right after the message. It is in Logs/taint.log until you start WoW again.")
	Settings.RegisterAddOnCategory(category)
end

local function OpenOptions()
	if InCombatLockdown() then
		ns.Say("the options cannot open in combat. Try again when it ends.")
		return
	end
	Settings.OpenToCategory(category:GetID())
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	CreateOptions()
	ApplyLog()
	SLASH_STEAMSKILLMAPPER1 = "/ssm"
	SlashCmdList.STEAMSKILLMAPPER = OpenOptions
	SteamSkillMapper_OpenOptions = OpenOptions -- Named in the .toc for the addon menu
end)
