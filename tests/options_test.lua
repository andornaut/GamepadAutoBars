local wow = dofile("tests/wow.lua")
local tests = {}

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

local function ChangeOneOfEach(game)
	game.choose("LT + A, X, Y, B", "Action Bar 3")
	game.choose("Consumables: 1st choice", "Combat items and bandages")
	assert(GamepadAutoBarsDB.sources.ltLetters == "BAR3")
	assert(GamepadAutoBarsDB.consumableOrder[1] == "BANDAGES")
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
	for title, text in pairs(GetTexts(game)) do
		assert(texts[title] == text, title .. " shows " .. text)
	end
end

-- Every saved option as text by its path, without the one that enables the bars and the record of macros.
local function GetSaved(value, path, saved)
	if type(value) ~= "table" then
		saved[path] = tostring(value)
		return saved
	end
	for key, child in pairs(value) do
		if path ~= "" or key ~= "autoBars" and key ~= "macros" then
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

function tests.turning_automatic_bars_off_and_on_keeps_every_choice()
	local game = wow.new()
	game.actions[1] = { "spell", 11 }
	game.login()
	local skips = { "Skip trade skills on bars", "Skip items on bars" }
	for _, name in ipairs(skips) do
		game.tick(name, false)
	end
	for _, dropdown in ipairs(game.dropdowns()) do
		local before = dropdown.text
		dropdown.Choose(dropdown.choices[dropdown.choices[1][2] == before and 2 or 1][1])
		assert(dropdown.text ~= before, dropdown.title)
		dropdown.onChange()
	end
	game.runTimers()
	local saved, texts = GetSaved(GamepadAutoBarsDB, "", {}), GetTexts(game)
	for _, isOn in ipairs({ false, true }) do
		game.tick("Enable automatic gamepad bars", isOn)
		local when = isOn and "on" or "off"
		AssertEqual(GetSaved(GamepadAutoBarsDB, "", {}), saved, when)
		AssertEqual(GetTexts(game), texts, when)
		for _, name in ipairs(skips) do
			assert(game.option(name):GetChecked() == false, when .. ": " .. name)
		end
		assert(game.option("Enable automatic gamepad bars"):GetChecked() == isOn)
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
		assert(choices[count][2] == "None", dropdown.title .. " has " .. choices[count][2] .. " last")
		for index = 2, count - 1 do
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
		["add-on menu"] = function() return GamepadAutoBars_OpenOptions end,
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
