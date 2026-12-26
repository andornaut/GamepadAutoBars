-- The options, opened with /ssm or the minimap button. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category

-- A dropdown would suit this, but in WoW's gamepad mode opening one that an addon made breaks later actions and
-- offers to disable the addon. These buttons step through the choices instead.
local function CreateStepButton(name, choices, db, key, onChange, tooltip)
	local function GetIndex()
		for index, choice in ipairs(choices) do
			if choice[1] == db[key] then
				return index
			end
		end
		return 1
	end
	local initializer
	initializer = CreateSettingsButtonInitializer(name, choices[GetIndex()][2], function(widget)
		local choice = choices[GetIndex() % #choices + 1]
		db[key] = choice[1]
		initializer.data.buttonText = choice[2]
		widget:SetText(choice[2])
		onChange()
	end, "Press for the next choice. " .. tooltip, true)
	return initializer
end

local function CreateOptions()
	local layout
	category, layout = Settings.RegisterVerticalLayoutCategory("Steam Skill Mapper")
	local function AddCheckbox(key, name, default, tooltip)
		local variable = "SteamSkillMapper_" .. key
		local setting = Settings.RegisterAddOnSetting(category, variable, key, SteamSkillMapperCharDB,
			Settings.VarType.Boolean, name, default)
		Settings.SetOnValueChangedCallback(variable, ns.ScheduleSync)
		Settings.CreateCheckbox(category, setting, tooltip)
		return setting
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Gamepad bars, for this character"))
	local copySetting = AddCheckbox("sync", "Fill the gamepad bars", true,
		"Fills each group below from its source, in order and without gaps. Changes made on the gamepad bars are "
		.. "overwritten. The normal action bars never change.")
	for _, group in ipairs(ns.GROUPS) do
		layout:AddInitializer(CreateStepButton(group.name, ns.SOURCES, SteamSkillMapperCharDB.sources, group.id,
			ns.ScheduleSync, "Groups with the same source share it: the first takes four abilities, the next takes the "
			.. "following four. Class means totems, forms, stances or auras."))
	end
	AddCheckbox("skipTrade", "Skip trade skills on bars", true, "Leaves out Cooking, Fishing and the like.")
	AddCheckbox("skipItems", "Skip items on bars", false, "Leaves out potions, food and other items.")
	layout:AddInitializer(CreateSettingsButtonInitializer("Earlier gamepad bars", "Restore", function()
		if ns.RestoreGamepadBars() then
			copySetting:SetValue(false)
		end
	end, "Stops filling and puts back what the gamepad bars held before.", true))

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Consumables, in order of preference"))
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice", "5th choice" }) do
		layout:AddInitializer(CreateStepButton(name, ns.CONSUMABLE_GROUPS, SteamSkillMapperCharDB.consumableOrder, index,
			ns.ScheduleSync, "Earlier choices get a button first. A group that is not chosen is not used."))
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Buttons"))
	for _, button in ipairs(ns.BUTTONS) do
		layout:AddInitializer(CreateStepButton(button.name, ns.GetButtonChoices(button), SteamSkillMapperDB, button.id,
			ns.ApplyButtons, "Travel is your mount, else Travel Form or Ghost Wolf, else auto-run."))
	end
	Settings.RegisterAddOnCategory(category)
end

local function OpenOptions()
	if InCombatLockdown() then
		print("Steam Skill Mapper: the options open after combat.")
		return
	end
	Settings.OpenToCategory(category:GetID())
end

local function CreateMinimapButton()
	local button = CreateFrame("Button", "SteamSkillMapperMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(19, 19)
	icon:SetPoint("CENTER")
	icon:SetTexture("Interface\\AddOns\\SteamSkillMapper\\Icon")
	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	local function Place()
		local angle = SteamSkillMapperDB.minimapAngle or math.rad(200)
		local radius = Minimap:GetWidth() / 2 + 8
		button:ClearAllPoints()
		button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
	end
	button:RegisterForDrag("LeftButton")
	button:SetScript("OnDragStart", function()
		button:SetScript("OnUpdate", function()
			local x, y = GetCursorPosition()
			local scale = Minimap:GetEffectiveScale()
			local centerX, centerY = Minimap:GetCenter()
			SteamSkillMapperDB.minimapAngle = math.atan2(y / scale - centerY, x / scale - centerX)
			Place()
		end)
	end)
	button:SetScript("OnDragStop", function() button:SetScript("OnUpdate", nil) end)
	button:SetScript("OnClick", OpenOptions)
	button:SetScript("OnEnter", function()
		GameTooltip:SetOwner(button, "ANCHOR_LEFT")
		GameTooltip:SetText("Steam Skill Mapper")
		GameTooltip:AddLine("Click for options. Drag to move.", 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Place()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	CreateOptions()
	CreateMinimapButton()
	SLASH_STEAMSKILLMAPPER1 = "/ssm"
	SlashCmdList.STEAMSKILLMAPPER = OpenOptions
end)
