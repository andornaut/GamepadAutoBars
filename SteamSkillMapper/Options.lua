-- The options, opened with /ssm or from WoW's addon menu. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category
local ORDINALS = { "1st", "2nd", "3rd", "4th", "5th", "6th" }

-- WoW's own log of what it blocks an addon from doing, in Logs/taint.log. WoW forgets this setting on /reload, and
-- turning it on again empties the file, so only quitting keeps a record.
local LOG_CVAR = "taintLog"
local function ApplyLog()
	local level = SteamSkillMapperDB.logProblems and "2" or "0"
	if C_CVar.GetCVar(LOG_CVAR) ~= level then
		C_CVar.SetCVar(LOG_CVAR, level)
	end
end

-- Buttons that step through choices, not dropdowns: in gamepad mode an addon's dropdown makes WoW block its own later
-- actions and blame the addon.
local steps = {} -- The choice of each step button, by its initializer

-- WoW reuses the rows for its own options, so they take right clicks only while they show a choice of ours.
local function AllowRightClicks(initializer)
	local InitFrame, Resetter = initializer.InitFrame, initializer.Resetter
	function initializer.InitFrame(self, row)
		InitFrame(self, row)
		row.Button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	end
	function initializer.Resetter(self, row)
		row.Button:RegisterForClicks("LeftButtonUp")
		Resetter(self, row)
	end
end

-- Each choice is a saved value and its label.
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
	initializer = CreateSettingsButtonInitializer(name, choices[GetIndex()][2], function(widget, mouseButton)
		local step = mouseButton == "RightButton" and -1 or 1
		Choose(choices[(GetIndex() - 1 + step) % #choices + 1][1])
		widget:SetText(initializer.data.buttonText)
		onChange()
	end, "Press for the next choice, or right-click for the previous one. " .. tooltip, true)
	AllowRightClicks(initializer)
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
	local function AddCheckbox(key, name, onChange, tooltip)
		local variable = "SteamSkillMapper_" .. key
		local setting = Settings.RegisterAddOnSetting(category, variable, key, SteamSkillMapperDB,
			Settings.VarType.Boolean, name, ns.CHECKBOX_DEFAULTS[key])
		Settings.SetOnValueChangedCallback(variable, onChange)
		Settings.CreateCheckbox(category, setting, tooltip)
	end
	local function AddStepButton(...)
		layout:AddInitializer(CreateStepButton(...))
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Gamepad bars"))
	AddCheckbox("fill", "Fill the gamepad bars", ns.ScheduleUpdate,
		"Fills the buttons below with what you choose for them, in order and without gaps. If you move an action in WoW's "
		.. "gamepad bar editor, it moves on the action bar too. Untick to put back what the gamepad bars held before.")
	for _, group in ipairs(ns.GROUPS) do
		AddStepButton(group.name, ns.SOURCES, SteamSkillMapperDB.sources, group.id, group.default,
			ns.ScheduleUpdate, "Rows with the same choice share it: the upper row takes the first four actions, the lower "
			.. "row the next four. Class means totems, forms, stances or auras. Commands means targeting: your target's "
			.. "target, the first other party member, focus, follow and yourself.")
	end
	AddCheckbox("skipTrade", "Skip trade skills on bars", ns.ScheduleUpdate,
		"Leaves out Cooking, Fishing and the like.")
	AddCheckbox("skipItems", "Skip items on bars", ns.ScheduleUpdate,
		"Leaves out potions, food and other items.")

	local function AddOrder(heading, choices, order, defaults)
		layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(heading))
		for index, default in ipairs(defaults) do
			AddStepButton(ORDINALS[index] .. " choice", choices, order, index, default, ns.ScheduleUpdate,
				"The 1st choice gets a button first. What you do not choose here is not used.")
		end
	end
	AddOrder("Consumables", ns.CONSUMABLE_KINDS, SteamSkillMapperDB.consumableOrder, ns.DEFAULT_CONSUMABLE_ORDER)
	AddOrder("Commands", ns.COMMANDS, SteamSkillMapperDB.commandOrder, ns.DEFAULT_COMMAND_ORDER)
	if ns.HasPet() then
		AddOrder("Pet commands", ns.PET_COMMANDS, SteamSkillMapperDB.petCommandOrder, ns.DEFAULT_PET_COMMAND_ORDER)
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Buttons"))
	for _, button in ipairs(ns.BUTTONS) do
		AddStepButton(button.name, ns.GetButtonChoices(button), SteamSkillMapperDB, button.id,
			button.default, ns.ApplyButtons, "Travel is your mount, else Travel Form or Ghost Wolf, else auto-run.")
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Problems"))
	AddCheckbox("logProblems", "Record blocked actions", ApplyLog,
		"Helps to find out why WoW says that this addon was blocked. To keep the "
			.. "record, quit WoW right after the message. It is in Logs/taint.log until you start WoW again.")
	Settings.RegisterAddOnCategory(category)

	EventRegistry:RegisterCallback("Settings.CategoryDefaulted", function(_, defaulted)
		if defaulted:GetID() == category:GetID() then
			ResetSteps()
		end
	end, steps)
	EventRegistry:RegisterCallback("Settings.Defaulted", ResetSteps, steps)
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
