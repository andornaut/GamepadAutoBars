-- The options, opened with /ssm or from WoW's addon menu. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category
local steps = {} -- The choice of each step button, by its initializer

-- A dropdown would suit this, but in WoW's gamepad mode opening one that an addon made breaks later actions and
-- offers to disable the addon. These buttons step through the choices instead.
local function CreateStepButton(name, choices, db, key, default, onChange, tooltip)
	local function GetIndex()
		for index, choice in ipairs(choices) do
			if choice[1] == db[key] then
				return index
			end
		end
		return 1
	end
	local initializer
	local function Choose(value)
		db[key] = value
		initializer.data.buttonText = choices[GetIndex()][2]
	end
	initializer = CreateSettingsButtonInitializer(name, choices[GetIndex()][2], function(widget)
		Choose(choices[GetIndex() % #choices + 1][1])
		widget:SetText(initializer.data.buttonText)
		onChange()
	end, "Press for the next choice. " .. tooltip, true)
	steps[initializer] = { Choose = Choose, default = default }
	return initializer
end

-- WoW's Defaults button resets only registered settings, which the step buttons are not.
local function ResetSteps()
	for _, step in pairs(steps) do
		step.Choose(step.default)
	end
	SettingsPanel:GetSettingsList().ScrollBox:ForEachFrame(function(row)
		local initializer = row:GetElementData()
		if steps[initializer] then
			row.Button:SetText(initializer.data.buttonText)
		end
	end)
	ns.ScheduleUpdate()
	ns.ApplyButtons()
end

local function CreateOptions()
	local layout
	category, layout = Settings.RegisterVerticalLayoutCategory("Steam Skill Mapper")
	local function AddCheckbox(key, name, default, tooltip)
		local variable = "SteamSkillMapper_" .. key
		local setting = Settings.RegisterAddOnSetting(category, variable, key, SteamSkillMapperCharDB,
			Settings.VarType.Boolean, name, default)
		Settings.SetOnValueChangedCallback(variable, ns.ScheduleUpdate)
		Settings.CreateCheckbox(category, setting, tooltip)
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Gamepad bars, for this character"))
	AddCheckbox("fill", "Fill the gamepad bars", true,
		"Fills the buttons below with what you choose for them, in order and without gaps. If you move an action in WoW's "
		.. "gamepad bar editor, it moves on the action bar too. Untick to put back what the gamepad bars held before.")
	for _, group in ipairs(ns.GROUPS) do
		layout:AddInitializer(CreateStepButton(group.name, ns.SOURCES, SteamSkillMapperCharDB.sources, group.id,
			group.default, ns.ScheduleUpdate, "Rows with the same choice share it: the upper row takes the first four "
			.. "actions, the lower row the next four. Class means totems, forms, stances or auras."))
	end
	AddCheckbox("skipTrade", "Skip trade skills on bars", true, "Leaves out Cooking, Fishing and the like.")
	AddCheckbox("skipItems", "Skip items on bars", false, "Leaves out potions, food and other items.")

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Consumables, for this character"))
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice", "5th choice" }) do
		layout:AddInitializer(CreateStepButton(name, ns.CONSUMABLE_KINDS, SteamSkillMapperCharDB.consumableOrder, index,
			ns.DEFAULT_CONSUMABLE_ORDER[index], ns.ScheduleUpdate, "The 1st choice gets a button first. What you do "
			.. "not choose here is not used."))
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Buttons, for every character"))
	for _, button in ipairs(ns.BUTTONS) do
		layout:AddInitializer(CreateStepButton(button.name, ns.GetButtonChoices(button), SteamSkillMapperDB, button.id,
			button.default, ns.ApplyButtons, "Travel is your mount, else Travel Form or Ghost Wolf, else auto-run."))
	end
	Settings.RegisterAddOnCategory(category)

	EventRegistry:RegisterCallback("Settings.CategoryDefaulted", function(_, defaulted)
		if defaulted:GetID() == category:GetID() then
			ResetSteps()
		end
	end)
	EventRegistry:RegisterCallback("Settings.Defaulted", ResetSteps)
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
