-- The options, opened with /gab or from WoW's addon menu. Loads last: the other files set the defaults it shows.
local _, ns = ...
local category
local LAYOUT_URL = "https://github.com/andornaut/GamepadAutoBars/blob/main/GamepadAutoBars/SteamLayout/"
	.. "controller_neptune_wow_forever.vdf"

-- WoW's own log of what it blocks an addon from doing, in Logs/taint.log. WoW forgets this setting on /reload, and
-- turning it on again empties the file, so only quitting keeps a record.
local LOG_CVAR = "taintLog"
local function ApplyLog()
	local level = GamepadAutoBarsDB.logProblems and "2" or "0"
	if C_CVar.GetCVar(LOG_CVAR) ~= level then
		C_CVar.SetCVar(LOG_CVAR, level)
	end
end

local function AddOptions()
	local db = GamepadAutoBarsDB
	local function AddCheckbox(key, name, onChange, tooltip)
		ns.AddCheckbox(name, db, key, ns.CHECKBOX_DEFAULTS[key], onChange, tooltip)
	end

	ns.AddHeading("Gamepad bars")
	AddCheckbox("fill", "Fill the gamepad bars", ns.ScheduleUpdate,
		"Fills the buttons below with what you choose for them, in order and without gaps. If you move an action in WoW's "
		.. "gamepad bar editor, it moves on the action bar too. Untick to put back what the gamepad bars held before.")
	for _, group in ipairs(ns.GROUPS) do
		ns.AddDropdown(group.name, ns.SOURCES, db.sources, group.id, group.default, ns.ScheduleUpdate,
			"Rows with the same choice share it: the upper row takes the first four actions, the lower row the next four. "
			.. "Class means totems, forms, stances or auras. Commands means targeting: your target's target, the first "
			.. "other party member, focus, yourself and follow.")
	end
	AddCheckbox("skipTrade", "Skip trade skills on bars", ns.ScheduleUpdate,
		"Leaves out Cooking, Fishing and the like.")
	AddCheckbox("skipItems", "Skip items on bars", ns.ScheduleUpdate,
		"Leaves out potions, food and other items.")

	ns.AddHeading("Consumables")
	for index, name in ipairs({ "1st choice", "2nd choice", "3rd choice", "4th choice", "5th choice" }) do
		ns.AddDropdown(name, ns.CONSUMABLE_KINDS, db.consumableOrder, index, ns.DEFAULT_CONSUMABLE_ORDER[index],
			ns.ScheduleUpdate, "The 1st choice gets a button first. What you do not choose here is not used.")
	end

	local function AddPlaces(heading, choices, chosen, defaults)
		ns.AddHeading(heading)
		for place, name in ipairs({ "Top", "Right", "Bottom", "Left" }) do
			ns.AddDropdown(name, choices, chosen, place, defaults[place], ns.ScheduleUpdate,
				"The command on this side of the D-pad, or of the letters if you chose them for commands.")
		end
	end
	AddPlaces("Commands", ns.COMMANDS, db.commands, ns.DEFAULT_COMMANDS)
	-- Shown to every class, because the options are for the whole account.
	AddPlaces("Pet commands", ns.PET_COMMANDS, db.petCommands, ns.DEFAULT_PET_COMMANDS)

	ns.AddHeading("Steam Controller")
	ns.AddText("These options need the WoW Forever layout in Steam. This addon cannot add it to Steam or check that "
		.. "it is in use, and without it they do nothing.\n\n"
		.. "1. Save the layout file in Steam's controller_base/templates folder\n"
		.. "2. Restart Steam\n"
		.. "3. Choose the \"WoW Forever\" template in Steam's controller settings\n"
		.. "4. Tick \"Enable Steam layout\"")
	ns.AddLink("Layout file", LAYOUT_URL, "Click the link, press Ctrl+C and paste it in a web browser. The same file is "
		.. "in this addon's SteamLayout folder.")
	AddCheckbox("steam", "Enable Steam layout", function()
		ns.ApplyController()
		ns.UpdateRows()
	end, "Makes the pads and the buttons below work with the layout. In gamepad mode, one left click in the world then "
		.. "only selects, and dragging with the left button does not turn the camera.")
	for _, button in ipairs(ns.CONTROLLER_BUTTONS) do
		ns.AddDropdown(button.name, ns.CONTROLLER_ACTIONS, db, button.id, button.default, ns.ApplyController,
			"Travel is your mount, else Travel Form or Ghost Wolf, else auto-run.", function() return db.steam end)
	end
	ns.UpdateRows()

	ns.AddHeading("Problems")
	AddCheckbox("logProblems", "Record blocked actions", ApplyLog,
		"Helps to find out why WoW says that this addon was blocked. To keep the "
			.. "record, quit WoW right after the message. It is in Logs/taint.log until you start WoW again.")
	ns.AddResetButton("All of these options", "Puts back every option on this page, for all your characters.")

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
	ApplyLog()
	SLASH_GAMEPADAUTOBARS1 = "/gab"
	SlashCmdList.GAMEPADAUTOBARS = ns.OpenOptions
	GamepadAutoBars_OpenOptions = ns.OpenOptions -- Named in the .toc for the addon menu
end)
