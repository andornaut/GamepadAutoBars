-- The options, opened with /ssm or from WoW's addon menu. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category

local function CreateOptions()
	local layout
	category, layout = Settings.RegisterVerticalLayoutCategory("Steam Skill Mapper")
	local function AddSetting(id, name, db, key, default, onChange)
		local variable = "SteamSkillMapper_" .. id
		local setting = Settings.RegisterAddOnSetting(category, variable, key, db, type(default), name, default)
		Settings.SetOnValueChangedCallback(variable, onChange)
		return setting
	end
	local function AddCheckbox(key, name, default, tooltip)
		Settings.CreateCheckbox(category,
			AddSetting(key, name, SteamSkillMapperCharDB, key, default, ns.ScheduleUpdate), tooltip)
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

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Gamepad bars, for this character"))
	AddCheckbox("fill", "Fill the gamepad bars", true,
		"Fills the buttons below with what you choose for them, in order and without gaps. If you move an action in WoW's "
		.. "gamepad bar editor, it moves on the action bar too. Untick to put back what the gamepad bars held before.")
	for _, group in ipairs(ns.GROUPS) do
		AddDropdown("source_" .. group.id, group.name, ns.SOURCES, SteamSkillMapperCharDB.sources, group.id, group.default,
			ns.ScheduleUpdate, "Rows with the same choice share it: the upper row takes the first four actions, the lower "
			.. "row the next four. Class means totems, forms, stances or auras.")
	end
	AddCheckbox("skipTrade", "Skip trade skills on bars", true, "Leaves out Cooking, Fishing and the like.")
	AddCheckbox("skipItems", "Skip items on bars", false, "Leaves out potions, food and other items.")

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Consumables, for this character"))
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice", "5th choice" }) do
		AddDropdown("consumable_" .. index, name, ns.CONSUMABLE_KINDS, SteamSkillMapperCharDB.consumableOrder, index,
			ns.DEFAULT_CONSUMABLE_ORDER[index], ns.ScheduleUpdate,
			"The 1st choice gets a button first. What you do not choose here is not used.")
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Buttons, for every character"))
	for _, button in ipairs(ns.BUTTONS) do
		AddDropdown("button_" .. button.id, button.name, ns.GetButtonChoices(button), SteamSkillMapperDB, button.id,
			button.default, ns.ApplyButtons, "Travel is your mount, else Travel Form or Ghost Wolf, else auto-run.")
	end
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
	SLASH_STEAMSKILLMAPPER1 = "/ssm"
	SlashCmdList.STEAMSKILLMAPPER = OpenOptions
	SteamSkillMapper_OpenOptions = OpenOptions -- Named in the .toc for the addon menu
end)
