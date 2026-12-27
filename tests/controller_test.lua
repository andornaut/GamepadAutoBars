local wow = dofile("tests/wow.lua")
local tests = {}

-- A game in which the Steam part is on.
local function new()
	local game = wow.new()
	GamepadAutoBarsDB = { steam = true }
	return game
end

function tests.is_off_and_leaves_wow_alone_by_default()
	local game = wow.new()
	game.login()
	assert(next(game.bindings) == nil)
end

function tests.the_checkbox_turns_everything_on_and_off()
	local game = wow.new()
	game.login()
	assert(game.option("Hold View").enabled == false)
	game.tick("Enable Steam layout", true)
	assert(game.option("Hold View").enabled == true)
	for key, action in pairs({
		["CTRL-F11"] = "TARGETMOUSEOVER",
		["CTRL-SHIFT-F11"] = "TOGGLEAUTORUN",
		["CTRL-F12"] = "TOGGLEWORLDMAP",
		["SHIFT-F11"] = "TOGGLEAUTORUN",
		["SHIFT-F12"] = "OPENALLBAGS",
		["CTRL-SHIFT-F12"] = "CLICK GamepadAutoBarsModeButton",
		["CTRL-SHIFT-F9"] = "CLICK GamepadAutoBarsModeButton",
		["CTRL-SHIFT-F10"] = "CLICK GamepadActionBarEditFrameEnterEditMode",
	}) do
		assert(game.bindings[key] == action, key)
	end
	game.tick("Enable Steam layout", false)
	assert(next(game.bindings) == nil)
end

function tests.options_for_automatic_bars_are_greyed_out_without_them()
	local game = wow.new()
	game.login()
	local names = { "Skip items on bars", "LT + D-pad", "Consumables: 1st choice", "Commands: Top", "Pet commands: Top" }
	local function AssertEnabled(isEnabled)
		for _, name in ipairs(names) do
			assert(game.option(name).enabled == isEnabled, name)
		end
	end
	AssertEnabled(true)
	game.tick("Enable automatic gamepad bars", false)
	AssertEnabled(false)
	assert(game.option("Reset to defaults").enabled ~= false)
	game.page:OnDefault()
	AssertEnabled(true)
end

function tests.travel_prefers_a_usable_mount_then_a_spell_then_auto_run()
	local game = new()
	game.mounts = { 5 }
	game.login()
	assert(game.bindings["SHIFT-F11"] == "TOGGLEAUTORUN")
	game.travelSpell = 2645
	game.fire("SPELLS_CHANGED")
	assert(game.bindings["SHIFT-F11"] == "SPELL Spell 2645")
	game.level = 40
	game.fire("PLAYER_LEVEL_UP")
	assert(game.bindings["SHIFT-F11"] == "CLICK GamepadAutoBarsMountButton")
	game.GamepadAutoBarsMountButton.OnClick()
	assert(game.mounted)
end

function tests.a_button_switches_gamepad_mode_except_in_combat()
	local game = new()
	game.login()
	assert(game.bindings["CTRL-SHIFT-F12"] == "CLICK GamepadAutoBarsModeButton")
	local function Click(isDown)
		game.GamepadAutoBarsModeButton.OnClick(nil, nil, isDown)
		return game.cvars.InputDeviceInterfaceStyle
	end
	assert(Click(true) == "1", "WoW reloads before the notice can show")
	assert(Click(false) == "0", "letting go early does not switch")
	Click(true)
	assert(Click(true) == "1", "the second key does not switch")
	assert(Click(false) == "1", "the release after a switch switches back")
	Click(true)
	game.inCombat = true
	assert(Click(true) == "1")
	game.inCombat = false
	assert(Click(false) == "1", "a press during combat switches after it")
end

function tests.combat_during_the_notice_is_reported_once()
	local game = new()
	game.login()
	local function Click(isDown) game.GamepadAutoBarsModeButton.OnClick(nil, nil, isDown) end
	Click(true)
	game.inCombat = true
	Click(false)
	Click(false)
	assert(#game.printed == 1, #game.printed .. " messages")
	assert(game.printed[1]:find("cannot change in combat", 1, true))
	assert(game.cvars.InputDeviceInterfaceStyle == "1")
end

function tests.a_left_click_only_selects_in_gamepad_mode()
	for style, action in pairs({ ["1"] = "TARGETMOUSEOVER", ["0"] = false }) do
		local game = new()
		game.cvars.InputDeviceInterfaceStyle = style
		game.login()
		assert((game.bindings.BUTTON1 or false) == action, style)
	end
end

function tests.a_choice_changes_a_button_after_combat()
	local game = new()
	game.cvars.InputDeviceInterfaceStyle = "0"
	game.login()
	game.inCombat = true
	game.choose("R4 (upper right back button)", "Bags")
	assert(game.bindings["CTRL-F12"] == "TOGGLEWORLDMAP")
	game.inCombat = false
	game.fire("PLAYER_REGEN_ENABLED")
	assert(game.bindings["CTRL-F12"] == "OPENALLBAGS")
end

function tests.every_command_can_go_on_a_button()
	local game = new()
	game.class = "HUNTER"
	local ns = game.login()
	for _, choices in ipairs({ ns.COMMANDS, ns.PET_COMMANDS }) do
		for _, choice in ipairs(choices) do
			game.choose("L4 (upper left back button)", choice[2])
			local expected = choice[1] ~= "NONE" and "MACRO " .. choice[1] or nil
			assert(game.bindings["CTRL-SHIFT-F11"] == expected, choice[1])
			assert(not expected or GetMacroInfo(choice[1]), choice[1] .. " has no macro")
		end
	end
end

function tests.the_holds_offer_only_what_the_back_buttons_do_not()
	local game = new()
	game.login()
	local function GetChoices(name)
		game.page:Show()
		local dropdown = game.option(name)
		dropdown:OnClick()
		local choices = game.listed()
		dropdown:OnClick()
		return choices
	end
	local names = { "Edit the gamepad bars", "Open the options", "Switch gamepad mode" }
	local held, pressed = GetChoices("Hold View"), GetChoices("R5 (lower right back button)")
	for _, name in ipairs(names) do
		assert(held[name] and not pressed[name], name)
		held[name] = nil
	end
	assert(next(held) == nil)
end

function tests.a_hold_opens_the_options()
	local game = new()
	game.login()
	game.choose("Hold Menu", "Open the options")
	assert(game.bindings["CTRL-SHIFT-F10"] == "CLICK GamepadAutoBarsOptionsButton")
	game.GamepadAutoBarsOptionsButton.OnClick()
	assert(game.opened == 7)
end

function tests.a_pet_command_does_nothing_for_other_classes()
	local game = new()
	GamepadAutoBarsDB.l4 = "Pet Attack"
	game.class = "MAGE"
	game.login()
	assert(game.bindings["CTRL-SHIFT-F11"] == nil)
	assert(not GetMacroInfo("Pet Attack"))
end

function tests.a_command_waits_until_macros_are_loaded_without_automatic_bars()
	local game = new()
	GamepadAutoBarsDB.autoBars = false
	GamepadAutoBarsDB.l4 = "Assist"
	game.macros = {}
	C_Timer.After(3, function() table.insert(game.macros, { name = "Assist", text = "/assist" }) end)
	game.login()
	assert(game.bindings["CTRL-SHIFT-F11"] == "MACRO Assist")
	assert(#game.macros == 1, "the macro was created twice")
end

local function ChangeOneOfEach(game)
	game.choose("LT + A, X, Y, B", "Action Bar 3")
	game.choose("Consumables: 1st choice", "Other items")
	game.choose("R4 (upper right back button)", "Bags")
	assert(GamepadAutoBarsDB.sources.ltLetters == "BAR3")
	assert(GamepadAutoBarsDB.consumableOrder[1] == "OTHER")
	assert(GamepadAutoBarsDB.r4 == "OPENALLBAGS")
end

local function GetTexts(game)
	local texts = {}
	for _, dropdown in ipairs(game.dropdowns()) do
		texts[dropdown.title] = dropdown.text
	end
	return texts
end

local function AssertDefaults(game, texts)
	game.runTimers()
	assert(GamepadAutoBarsDB.sources.ltLetters == "BAR2")
	assert(GamepadAutoBarsDB.consumableOrder[1] == "POTIONS")
	assert(GamepadAutoBarsDB.autoBars == true)
	assert(GamepadAutoBarsDB.r4 == "TOGGLEWORLDMAP")
	for title, text in pairs(GetTexts(game)) do
		assert(texts[title] == text, title .. " shows " .. text)
	end
end

-- Every saved option as text by its path, without the two that enable a part of the addon and the record of macros.
local function GetSaved(value, path, saved)
	if type(value) ~= "table" then
		saved[path] = tostring(value)
		return saved
	end
	for key, child in pairs(value) do
		if path ~= "" or key ~= "autoBars" and key ~= "steam" and key ~= "macros" then
			GetSaved(child, path .. "/" .. key, saved)
		end
	end
	return saved
end

local function AssertEqual(actual, expected, when)
	for key, value in pairs(expected) do
		assert(actual[key] == value, ("%s: %s is %s instead of %s"):format(when, key, tostring(actual[key]), value))
	end
	for key in pairs(actual) do
		assert(expected[key], when .. ": " .. key .. " is new")
	end
end

function tests.turning_a_part_off_and_on_keeps_every_choice()
	local game = wow.new()
	game.actions[1] = { "spell", 11 }
	game.login()
	local skips = { "Skip trade skills on bars", "Skip items on bars" }
	for _, name in ipairs(skips) do
		game.tick(name, false)
	end
	game.tick("Enable Steam layout", true)
	for _, dropdown in ipairs(game.dropdowns()) do
		local before = dropdown.text
		dropdown.Choose(dropdown.choices[dropdown.choices[1][2] == before and 2 or 1][1])
		assert(dropdown.text ~= before, dropdown.title)
		dropdown.onChange()
	end
	game.runTimers()
	local saved, texts = GetSaved(GamepadAutoBarsDB, "", {}), GetTexts(game)
	local parts = { "Enable automatic gamepad bars", "Enable Steam layout" }
	for _, isOn in ipairs({ false, true }) do
		for _, part in ipairs(parts) do
			game.tick(part, isOn)
			local when = part .. (isOn and " on" or " off")
			AssertEqual(GetSaved(GamepadAutoBarsDB, "", {}), saved, when)
			AssertEqual(GetTexts(game), texts, when)
			for _, name in ipairs(skips) do
				assert(game.option(name):GetChecked() == false, when .. ": " .. name)
			end
		end
		assert(game.option(parts[1]):GetChecked() == isOn and game.option(parts[2]):GetChecked() == isOn)
	end
end

function tests.a_second_press_resets_the_options()
	local game = wow.new()
	game.login()
	local texts, button = GetTexts(game), game.option("Reset to defaults")
	ChangeOneOfEach(game)
	game.tick("Enable automatic gamepad bars", false)
	button:OnClick()
	button:OnLeave()
	button:OnClick()
	assert(GamepadAutoBarsDB.sources.ltLetters == "BAR3", "a press before leaving the button counted")
	button:OnClick()
	AssertDefaults(game, texts)
end

function tests.the_edit_button_opens_wows_editor_outside_combat()
	for style, isEnabled in pairs({ ["1"] = true, ["0"] = false }) do
		local game = wow.new()
		game.cvars.InputDeviceInterfaceStyle = style
		game.login()
		local button = game.option("Edit the gamepad bars")
		assert(button["attribute-clickbutton"] == GamepadActionBarEditFrameEnterEditMode)
		assert(button.enabled == isEnabled, style)
		local page = button.parent
		game.fire("PLAYER_REGEN_DISABLED")
		assert(button.parent ~= page and not button:IsShown(), "the page is protected in combat")
		game.fire("PLAYER_REGEN_ENABLED")
		assert(button.parent == page and button:IsShown())
	end
end

function tests.every_dropdown_offers_its_default()
	local game = wow.new()
	game.login()
	for _, dropdown in ipairs(game.dropdowns()) do
		local default = dropdown.GetValue()
		game.choose(dropdown.title, dropdown.text)
		assert(dropdown.GetValue() == default, dropdown.title .. " does not offer " .. default)
	end
end

function tests.choices_are_alphabetical_with_none_and_leave_as_it_is_last()
	local game = wow.new()
	game.login()
	for _, dropdown in ipairs(game.dropdowns()) do
		local choices = dropdown.choices
		local count = #choices - (choices[#choices][2] == "Leave as it is" and 1 or 0)
		if not dropdown.title:find("Hold", 1, true) then -- The holds have no None
			assert(choices[count][2] == "None", dropdown.title .. " has " .. choices[count][2] .. " last")
			count = count - 1
		end
		for index = 2, count do
			assert(choices[index - 1][2] < choices[index][2], dropdown.title .. ": " .. choices[index][2])
		end
	end
end

function tests.the_gamepad_cursor_enters_the_list_and_comes_back()
	local game = wow.new()
	game.login()
	local dropdown = game.option("LT + A, X, Y, B")
	game.page:Show()
	dropdown:OnClick()
	assert(game.cursorIn == "list" and game.cursorOn.text == "Action Bar 2")
	game.listed()["Action Bar 5"]:OnClick()
	assert(game.cursorIn == "window" and next(game.listed()) == nil)
	dropdown:OnClick()
	assert(game.cursorIn == "list")
	assert(dropdown.text == "Action Bar 5" and game.cursorOn.text == "Action Bar 5")
	assert(game.cursorOn.parent.SmartNavigationCloseHandler() == true, "B also leaves the page")
	assert(game.cursorIn == "window" and next(game.listed()) == nil)
	assert(GamepadAutoBarsDB.sources.ltLetters == "BAR5")
end

function tests.the_list_closes_for_combat_a_click_elsewhere_and_the_page()
	for name, close in pairs({
		combat = function(game) game.fire("PLAYER_REGEN_DISABLED") end,
		click = function(game) game.fire("GLOBAL_MOUSE_DOWN") end,
		page = function(game)
			game.page:Hide()
			game.page:Show()
		end,
	}) do
		local game = wow.new()
		game.login()
		game.page:Show()
		game.option("LT + D-pad"):OnClick()
		assert(next(game.listed()), name)
		close(game)
		assert(next(game.listed()) == nil, name .. " leaves the list open")
	end
end

function tests.the_dropdowns_leave_the_gamepad_cursor_alone_in_mouse_mode()
	local game = wow.new()
	game.cvars.InputDeviceInterfaceStyle = "0"
	game.login()
	game.choose("LT + D-pad", "Action Bar 7") -- The stand-in fails if the cursor moves
	assert(game.cursorIn == nil)
end

function tests.in_combat_only_the_mouse_opens_a_dropdown()
	for style, isOpen in pairs({ ["0"] = true, ["1"] = false }) do
		local game = wow.new()
		game.cvars.InputDeviceInterfaceStyle = style
		game.login()
		game.inCombat = true
		game.page:Show()
		game.option("LT + D-pad"):OnClick()
		assert((next(game.listed()) ~= nil) == isOpen, style)
	end
end

function tests.entering_the_page_selects_an_option_that_shows()
	local game = wow.new()
	game.login()
	SettingsPanel:FocusContainer()
	assert(game.cursorOn == nil, "the page was not open")
	game.page:Show()
	SettingsPanel:FocusContainer()
	assert(game.cursorOn == "first option")
end

function tests.the_slash_command_and_the_addon_menu_open_the_options()
	for name, getOpen in pairs({
		["slash command"] = function() return SlashCmdList.GAMEPADAUTOBARS end,
		["addon menu"] = function() return GamepadAutoBars_OpenOptions end,
	}) do
		local game = wow.new()
		game.login()
		local open = getOpen()
		game.inCombat = true
		open("GamepadAutoBars", "LeftButton")
		assert(game.opened == nil, name)
		game.inCombat = false
		open("GamepadAutoBars", "LeftButton")
		assert(game.opened == 7, name)
	end
end

return tests
