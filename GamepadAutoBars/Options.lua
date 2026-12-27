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
	ns.AddText("Choose what goes on each group of four buttons. The addon updates your gamepad bars when your action "
		.. "bars or bags change.")
	AddCheckbox("autoBars", "Enable automatic gamepad bars", function()
		ns.ScheduleUpdate()
		ns.UpdateRows()
	end, "Fills your gamepad bars automatically using the options below. If you move an action in WoW's gamepad bar "
		.. "editor, it moves on your action bar too. Turn it off to revert.")
	AddCheckbox("skipTrade", "Skip trade skills on bars", ns.ScheduleUpdate,
		"Ignores trade skills on your action bars, such as Cooking and Fishing.", AreAutoBarsOn)
	AddCheckbox("skipItems", "Skip items on bars", ns.ScheduleUpdate,
		"Ignores items on your action bars, such as potions and food.", AreAutoBarsOn)
	local function UpdateSources()
		ns.ScheduleUpdate()
		ns.UpdateRows()
	end
	ns.AddColumnNames("Fill with", "If empty")
	for _, group in ipairs(ns.GROUPS) do
		ns.AddDropdownPair(group.name, group.id, UpdateSources, {
			choices = ns.SOURCES, db = db.sources, default = group.default, isUsable = AreAutoBarsOn,
			tooltip = "Choose what goes on these four buttons. If you choose the same thing for two rows, the upper row "
				.. "gets the first four actions and the lower row gets the next four. If you choose \"Commands\" or \"Pet "
				.. "commands\" for both rows, they get the same four commands. Class abilities are your totems, forms, "
				.. "stances or auras. Choose \"Leave as it is\" to set up the buttons yourself in WoW's gamepad bar editor.",
		}, {
			choices = ns.FALLBACKS, db = db.fallbacks, default = group.fallback or "NONE",
			isUsable = function() return db.autoBars and db.sources[group.id] ~= "MANUAL" end,
			tooltip = "Choose what goes on any buttons that \"Fill with\" leaves empty. The addon only uses actions that "
				.. "aren't already on your gamepad bars.",
		})
	end

	ns.AddHeading("Consumables")
	ns.AddText("Buttons set to Consumables show the best items in your bags, starting with your 1st choice.")
	if not GetLocale():find("^en") then
		ns.AddText("The addon only recognizes items with English descriptions, so some buttons may stay "
			.. "empty in your language.")
	end
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice" }) do
		ns.AddDropdown(name, ns.CONSUMABLE_KINDS, db.consumableOrder, index, ns.DEFAULT_CONSUMABLE_ORDER[index],
			ns.ScheduleUpdate, "The addon only uses the kinds of items you choose here.", AreAutoBarsOn)
	end

	local function AddPlaces(heading, text, choices, chosen, defaults)
		ns.AddHeading(heading)
		ns.AddText(text)
		for place, name in ipairs({ "Top", "Right", "Bottom", "Left" }) do
			ns.AddDropdown(name, choices, chosen, place, defaults[place], ns.ScheduleUpdate,
				"Choose a command for this side of the D-pad. If you put commands on A, X, Y and B, the button in the "
				.. "same position gets this command.", AreAutoBarsOn)
		end
	end
	AddPlaces("Commands",
		"Choose what each button does in rows set to \"Commands\". Each command is a macro, so you can edit it.",
		ns.COMMANDS, db.commands, ns.DEFAULT_COMMANDS)
	-- Shown to every class, because the options are for the whole account.
	AddPlaces("Pet commands", "Choose what each button does in rows set to \"Pet commands\". Only hunters and "
		.. "warlocks can use pet commands.",
		ns.PET_COMMANDS, db.petCommands, ns.DEFAULT_PET_COMMANDS)

	ns.AddHeading("Steam Controller")
	ns.AddText("You need the WoW Forever layout in Steam to use these options. The addon can't install it for you or "
		.. "tell whether you're using it.\n\n"
		.. "1. Copy the file in this addon's SteamLayout folder into Steam's controller_base/templates folder\n"
		.. "2. Restart Steam\n"
		.. "3. Choose the \"WoW Forever\" template in Steam's controller settings\n"
		.. "4. Tick \"Enable Steam layout\"\n\n"
		.. "For full instructions, see\ngithub.com/andornaut/GamepadAutoBars")
	AddCheckbox("steam", "Enable Steam layout", function()
		ns.ApplyController()
		ns.UpdateRows()
	end, "Turns on the pads and the buttons below. In gamepad mode, a single left click in the game world only "
		.. "selects what you click. You also can't turn the camera by dragging with the left mouse button.")
	for _, button in ipairs(ns.CONTROLLER_BUTTONS) do
		local choices = button.isHold and ns.HOLD_ACTIONS or ns.BUTTON_ACTIONS
		local tooltip = button.isHold and "You can't use these in combat."
			or "Travel uses your mount. If you don't have one, it uses Travel Form or Ghost Wolf. Only hunters and "
			.. "warlocks can use pet commands."
		ns.AddDropdown(button.name, choices, db, button.id, button.default, ns.ApplyController, tooltip,
			function() return db.steam end)
	end
	ns.UpdateRows()

	ns.AddButtons("Opens WoW's gamepad bar editor. You need to be in gamepad mode and out of combat.",
		"Resets every option on this page for all your characters.")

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
