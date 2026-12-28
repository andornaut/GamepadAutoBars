-- The options and the /gab command. The options open with /gab or from WoW's add-on menu. Loads last: the other files
-- set the defaults that the options show.
local _, ns = ...
local category

local function AddOptions()
	local db = GamepadAutoBarsDB
	local function AddCheckbox(key, name, onChange, tooltip, isUsable)
		ns.AddCheckbox(name, db, key, ns.CHECKBOX_DEFAULTS[key], onChange, tooltip, isUsable)
	end
	local function AreAutoBarsOn() return db.autoBars end
	local function UpdateAll()
		ns.ScheduleUpdate()
		ns.UpdateRows()
	end

	ns.AddHeading("Gamepad bars")
	ns.AddText("Choose what goes on the four buttons in each row. The add-on keeps them up to date.")
	AddCheckbox("autoBars", "Enable automatic gamepad bars", UpdateAll,
		"Fills your gamepad bars for you. Changes you make in WoW's gamepad bar editor also change your action bars.")
	AddCheckbox("skipTrade", "Skip trade skills on bars", ns.ScheduleUpdate,
		"Skips trade skills like Cooking and Fishing when filling a row from an action bar.", AreAutoBarsOn)
	AddCheckbox("skipItems", "Skip items on bars", ns.ScheduleUpdate,
		"Skips items like potions and food when filling a row from an action bar.", AreAutoBarsOn)
	ns.AddColumnNames("Fill with", "If empty")
	for _, group in ipairs(ns.GROUPS) do
		ns.AddDropdownPair(group.name, group.id, UpdateAll, function() return ns.GetGroupStatus(group.id) end, {
			choices = ns.SOURCES, db = db.sources, default = group.default, isUsable = AreAutoBarsOn,
			tooltip = "If two rows have the same choice, the lower row continues where the upper row stops. Class abilities are "
				.. "totems, forms, stances or auras. Choose \"Leave as it is\" to set up the buttons yourself in WoW's "
				.. "gamepad bar editor.",
		}, {
			choices = ns.FALLBACKS, db = db.fallbacks, default = "NONE",
			isUsable = function() return db.autoBars and db.sources[group.id] ~= "MANUAL" end,
			tooltip = "What goes on any buttons that \"Fill with\" leaves empty.",
		})
	end

	ns.AddHeading("Consumables")
	ns.AddText("Rows set to \"Consumables\" show the best items in your bags, starting with your 1st choice.")
	if not GetLocale():find("^en") then
		ns.AddText("The add-on may not recognize every item in your language, so some buttons may stay empty.")
	end
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice" }) do
		ns.AddDropdown(name, ns.CONSUMABLE_KINDS, db.consumableOrder, index, ns.DEFAULT_CONSUMABLE_ORDER[index],
			ns.ScheduleUpdate,
			"Combat items are Healthstones and items that give you energy, rage or a short boost in combat.", AreAutoBarsOn)
	end

	local function AddPlaces(heading, text, choices, chosen, defaults)
		ns.AddHeading(heading)
		ns.AddText(text)
		for place, name in ipairs({ "Top", "Right", "Bottom", "Left" }) do
			ns.AddDropdown(name, choices, chosen, place, defaults[place], ns.ScheduleUpdate,
				"Choose a command for this direction on the D-pad or the matching A, X, Y or B button.", AreAutoBarsOn)
		end
	end
	AddPlaces("Commands",
		"Choose the four commands for rows set to \"Commands\". You can edit their macros in WoW's macro window.",
		ns.COMMANDS, db.commands, ns.DEFAULT_COMMANDS)
	-- Shown to every class, because the options are for the whole account.
	AddPlaces("Pet commands",
		"Choose the four commands for rows set to \"Pet commands\". Only hunters and warlocks can use them.",
		ns.PET_COMMANDS, db.petCommands, ns.DEFAULT_PET_COMMANDS)
	ns.UpdateRows()

	ns.AddButtons("Opens WoW's gamepad bar editor. You need to be in gamepad mode and out of combat.",
		"Resets every option on this page for all your characters.")

	category = Settings.RegisterCanvasLayoutCategory(ns.page, "Gamepad Auto Bars")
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
	AddOptions()
	SLASH_GAMEPADAUTOBARS1 = "/gab"
	SlashCmdList.GAMEPADAUTOBARS = function(text)
		if strtrim(text):lower() == "consumables" then
			ns.PrintConsumables()
		else
			OpenOptions()
		end
	end
	GamepadAutoBars_OpenOptions = OpenOptions -- Named in the .toc for the add-on menu
end)
