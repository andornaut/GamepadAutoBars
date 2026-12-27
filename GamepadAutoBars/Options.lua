-- The options, opened with /gab or from WoW's addon menu. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category

local function AddOptions()
	local db = GamepadAutoBarsDB
	local function AddCheckbox(key, name, onChange, tooltip, isUsable)
		ns.AddCheckbox(name, db, key, ns.CHECKBOX_DEFAULTS[key], onChange, tooltip, isUsable)
	end
	local function AreAutoBarsOn() return db.autoBars end

	ns.AddHeading("Gamepad bars")
	ns.AddText("Choose what each group of buttons shows. The addon fills them in order and keeps them up to date.")
	AddCheckbox("autoBars", "Enable automatic gamepad bars", function()
		ns.ScheduleUpdate()
		ns.UpdateRows()
	end, "Fills the buttons below with what you choose for them, in order and without gaps. If you move an action in "
		.. "WoW's gamepad bar editor, it moves on the action bar too. Turn it off to put back what the "
		.. "gamepad bars held before. Your choices below are kept.")
	AddCheckbox("skipTrade", "Skip trade skills on bars", ns.ScheduleUpdate,
		"Leaves out Cooking, Fishing and the like.", AreAutoBarsOn)
	AddCheckbox("skipItems", "Skip items on bars", ns.ScheduleUpdate,
		"Leaves out potions, food and other items.", AreAutoBarsOn)
	local function UpdateSources()
		ns.ScheduleUpdate()
		ns.UpdateRows()
	end
	ns.AddColumnNames("Show", "Fill empty slots with")
	for _, group in ipairs(ns.GROUPS) do
		ns.AddDropdownPair(group.name, group.id, UpdateSources, {
			choices = ns.SOURCES, db = db.sources, default = group.default, isUsable = AreAutoBarsOn,
			tooltip = "Rows with the same choice share it: the upper row takes the first four actions, the lower row the "
				.. "next four. Class abilities are totems, forms, stances or auras. Commands are targeting, following and "
				.. "attacking, and are the same in every row. Leave as it is means that you fill the buttons yourself in "
				.. "WoW's gamepad bar editor.",
		}, {
			choices = ns.FALLBACKS, db = db.fallbacks, default = group.fallback or "NONE",
			isUsable = function() return db.autoBars and db.sources[group.id] ~= "MANUAL" end,
			tooltip = "Fills the buttons that the first choice leaves empty, with what no other row shows.",
		})
	end

	ns.AddHeading("Consumables")
	ns.AddText("For buttons set to Consumables: the best items in your bags. The 1st choice gets a button first.")
	if not GetLocale():find("^en") then
		ns.AddText("Only items with English descriptions are recognized, so these buttons can stay empty in your language.")
	end
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice" }) do
		ns.AddDropdown(name, ns.CONSUMABLE_KINDS, db.consumableOrder, index, ns.DEFAULT_CONSUMABLE_ORDER[index],
			ns.ScheduleUpdate, "What you do not choose here is not used.", AreAutoBarsOn)
	end

	local function AddPlaces(heading, text, choices, chosen, defaults)
		ns.AddHeading(heading)
		ns.AddText(text)
		for place, name in ipairs({ "Top", "Right", "Bottom", "Left" }) do
			ns.AddDropdown(name, choices, chosen, place, defaults[place], ns.ScheduleUpdate,
				"The command on this side of the D-pad, or of the letters if you chose them for commands.", AreAutoBarsOn)
		end
	end
	AddPlaces("Commands",
		"For buttons set to Commands: what each button does. Each command is a macro that you can edit.",
		ns.COMMANDS, db.commands, ns.DEFAULT_COMMANDS)
	-- Shown to every class, because the options are for the whole account.
	AddPlaces("Pet commands", "For buttons set to Pet commands. Only hunters and warlocks get them.",
		ns.PET_COMMANDS, db.petCommands, ns.DEFAULT_PET_COMMANDS)

	ns.AddHeading("Steam Controller")
	ns.AddText("These options need the WoW Forever layout in Steam. This addon cannot add it to Steam or check that "
		.. "it is in use, and without it they do nothing.\n\n"
		.. "1. Copy the file in this addon's SteamLayout folder into Steam's controller_base/templates folder\n"
		.. "2. Restart Steam\n"
		.. "3. Choose the \"WoW Forever\" template in Steam's controller settings\n"
		.. "4. Tick \"Enable Steam layout\"\n\n"
		.. "Full steps, with the folder for your system:\ngithub.com/andornaut/GamepadAutoBars")
	AddCheckbox("steam", "Enable Steam layout", function()
		ns.ApplyController()
		ns.UpdateRows()
	end, "Makes the pads and the buttons below work with the layout. In gamepad mode, one left click in the world then "
		.. "only selects, and dragging with the left button does not turn the camera.")
	for _, button in ipairs(ns.CONTROLLER_BUTTONS) do
		local choices = button.isHold and ns.HOLD_ACTIONS or ns.BUTTON_ACTIONS
		local tooltip = button.isHold and "None of these work in combat."
			or "Travel is your mount, else Travel Form or Ghost Wolf. The commands are the same as on the gamepad "
			.. "bars. Pet commands are only for hunters and warlocks."
		ns.AddDropdown(button.name, choices, db, button.id, button.default, ns.ApplyController, tooltip,
			function() return db.steam end)
	end
	ns.UpdateRows()

	ns.AddButtons("Opens WoW's gamepad bar editor. Only in gamepad mode, and not in combat.",
		"Puts back every option on this page, for all your characters.")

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
	GamepadAutoBars_OpenOptions = ns.OpenOptions -- Named in the .toc for the addon menu
end)
