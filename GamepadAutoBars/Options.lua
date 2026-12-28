-- The options, opened with /gab or from WoW's add-on menu. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category

local function AddOptions()
	local db = GamepadAutoBarsDB
	local function AddCheckbox(key, name, onChange, tooltip, isUsable)
		ns.AddCheckbox(name, db, key, ns.CHECKBOX_DEFAULTS[key], onChange, tooltip, isUsable)
	end
	local function AreAutoBarsOn() return db.autoBars end

	ns.AddHeading("Gamepad bars")
	ns.AddText("Choose what goes on the four buttons in each row. The add-on keeps them up to date.")
	AddCheckbox("autoBars", "Enable automatic gamepad bars", function()
		ns.ScheduleUpdate()
		ns.UpdateRows()
	end, "Fills your gamepad bars for you. Changes you make in WoW's gamepad bar editor also change your action "
		.. "bars.")
	AddCheckbox("skipTrade", "Skip trade skills on bars", ns.ScheduleUpdate,
		"Skips trade skills like Cooking and Fishing when filling a row from an action bar.", AreAutoBarsOn)
	AddCheckbox("skipItems", "Skip items on bars", ns.ScheduleUpdate,
		"Skips items like potions and food when filling a row from an action bar.", AreAutoBarsOn)
	local function UpdateSources()
		ns.ScheduleUpdate()
		ns.UpdateRows()
	end
	ns.AddColumnNames("Fill with", "If empty")
	for _, group in ipairs(ns.GROUPS) do
		ns.AddDropdownPair(group.name, group.id, UpdateSources, {
			choices = ns.SOURCES, db = db.sources, default = group.default, isUsable = AreAutoBarsOn,
			tooltip = "If two rows have the same choice, the lower row continues where the upper row stops. Class abilities are "
				.. "totems, forms, stances or auras. Choose \"Leave as it is\" to set up the buttons yourself in WoW's "
				.. "gamepad bar editor.",
		}, {
			choices = ns.FALLBACKS, db = db.fallbacks, default = group.fallback or "NONE",
			isUsable = function() return db.autoBars and db.sources[group.id] ~= "MANUAL" end,
			tooltip = "What goes on any buttons that \"Fill with\" leaves empty.",
		})
	end

	ns.AddHeading("Consumables")
	ns.AddText("Rows set to \"Consumables\" show the best items in your bags, starting with your 1st choice.")
	if not GetLocale():find("^en") then
		ns.AddText("Only items with English descriptions work, so some buttons may stay empty.")
	end
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice" }) do
		ns.AddDropdown(name, ns.CONSUMABLE_KINDS, db.consumableOrder, index, ns.DEFAULT_CONSUMABLE_ORDER[index],
			ns.ScheduleUpdate,
			"Potions include Healthstones and items that give you energy, rage or a short boost in combat.", AreAutoBarsOn)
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

	ns.AddHeading("Steam Controller")
	ns.AddText("These options only work with the WoW Forever layout in Steam. To install it:\n\n"
		.. "1. Copy the file in this add-on's SteamLayout folder into Steam's controller_base/templates folder\n"
		.. "2. Restart Steam\n"
		.. "3. Choose the \"WoW Forever\" template in Steam's controller settings\n"
		.. "4. Tick \"Enable Steam layout\"\n\n"
		.. "Full instructions:\ngithub.com/andornaut/GamepadAutoBars")
	AddCheckbox("steam", "Enable Steam layout", function()
		ns.ApplyController()
		ns.UpdateRows()
	end, "Turns on the buttons below. Press either pad to select what you're pointing at. In gamepad mode, a single "
		.. "left click in the game world only selects, and only the right mouse button turns the camera.")
	for _, button in ipairs(ns.CONTROLLER_BUTTONS) do
		local choices = button.isHold and ns.HOLD_ACTIONS or ns.BUTTON_ACTIONS
		local tooltip = button.isHold and "Not available in combat."
			or "Travel uses your mount. Without one, it uses Travel Form or Ghost Wolf. Only hunters and warlocks can "
			.. "use pet commands."
		ns.AddDropdown(button.name, choices, db, button.id, button.default, ns.ApplyController, tooltip,
			function() return db.steam end)
	end
	ns.UpdateRows()

	ns.AddButtons("Opens WoW's gamepad bar editor. You need to be in gamepad mode and out of combat.",
		"Resets every option on this page for all your characters. This turns off the Steam layout.")

	category = Settings.RegisterCanvasLayoutCategory(ns.page, "Gamepad Auto Bars")
	Settings.RegisterAddOnCategory(category)
end

function ns.OpenOptions()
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
	SlashCmdList.GAMEPADAUTOBARS = ns.OpenOptions
	GamepadAutoBars_OpenOptions = ns.OpenOptions -- Named in the .toc for the add-on menu
end)
