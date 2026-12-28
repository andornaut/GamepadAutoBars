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
	game.choose("Consumables: Top", "Food and drink")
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
	assert(table.concat(GamepadAutoBarsDB.consumableButtons, " ") == "BANDAGES POTIONS BANDAGES POTIONS")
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

local ITEMS = {
	[118] = { 1, "Restores 70 to 90 health.", 1, 5 },
	[1251] = { 7, "Heals 66 damage over 6 sec.", 1, 5 },
	[2455] = { 1, "Restores 140 to 180 mana.", 5, 15 },
	[2456] = { 1, "Restores 90 to 150 mana and health.", 5, 15 },
	[4540] = { 5, "Restores 61 health over 18 sec. Must remain seated while eating.", 1, 5 },
	[7] = { 8, "Throws a snowball.", 1, 1 },
	[3012] = { 4, "Increases the target's Agility by 5 for 30 min.", 20, 20 },
}

local function Start(bags, change)
	local game = wow.new()
	game.items, game.bags = ITEMS, bags
	game.actions[1], game.actions[61], game.actions[62] = { "spell", 11 }, { "spell", 21 }, { "spell", 22 }
	if change then
		change(game)
	end
	game.login()
	return game
end

-- The tooltip of an option without its last line, which explains the option.
local function Hover(game, name)
	local control = game.option(name)
	control:OnEnter()
	return table.concat(game.tooltip.lines, "|", 1, #game.tooltip.lines - 1)
end

local function AssertStatus(game, name, expected)
	local status = Hover(game, name)
	assert(status == expected, ("%s shows '%s'"):format(name, status))
end

function tests.a_row_shows_what_it_holds()
	local game = Start({ 118, 2455 })
	game.choose("Consumables: 3rd choice", "None")
	AssertStatus(game, "Gamepad bars: D-pad", "2 consumables · 2 empty slots|Found no usable Healthstone, bandage, "
		.. "scroll or elixir in your bags.")
	AssertStatus(game, "RT + A, X, Y, B", "1 from Action Bar 1 · 3 empty slots")
	AssertStatus(game, "LT + D-pad", "4 commands")
	AssertStatus(game, "LT + RT + A, X, Y, B", "4 empty slots")
	GamepadAutoBarsDB.fallbacks.dpad = "BAR3"
	game.actions[49], game.actions[50], game.actions[51] = { "spell", 31 }, { "spell", 32 }, { "macro", "Heal" }
	game.choose("Consumables: 2nd choice", "None")
	for _, name in ipairs({ "Gamepad bars: D-pad", "Gamepad bars: D-pad, then" }) do
		AssertStatus(game, name, "2 consumables · 2 from Action Bar 3|Found no usable Healthstone, bandage, "
			.. "scroll or elixir in your bags.")
	end
	game.choose("Gamepad bars: D-pad", "Leave as it is")
	AssertStatus(game, "Gamepad bars: D-pad", "")
	assert(Hover(game, "Skip items on bars") == "")
end

function tests.a_row_names_the_bar_of_a_form_and_one_empty_slot()
	local game = Start({}, function(game)
		game.stanceBar = 7
		for index = 1, 3 do
			game.actions[72 + index] = { "spell", 70 + index }
		end
	end)
	AssertStatus(game, "RT + A, X, Y, B", "3 from your form or stance bar · 1 empty slot")
end

function tests.a_row_gives_a_reason_only_when_it_is_certain()
	local function Unread(game)
		game.items = { [118] = ITEMS[118], [999] = { 5, "", 1, 5 } }
	end
	AssertStatus(Start({ 118, 999 }, Unread), "Gamepad bars: D-pad", "1 consumable · 3 empty slots")
	local function NoSpell(game)
		game.items = { [999] = { 7, "", 1, 5, hasNoSpell = true } }
	end
	AssertStatus(Start({ 999 }, NoSpell), "Gamepad bars: D-pad", "4 empty slots")
	-- A lower row with consumables is empty because the upper row took them.
	local game = Start({ 118 })
	game.choose("LT + D-pad", "Consumables")
	AssertStatus(game, "LT + D-pad", "4 empty slots")
end

function tests.a_reason_leaves_out_what_the_class_cannot_use()
	local game = Start({ 118, 4540 }, function(game) game.class = "WARRIOR" end)
	game.choose("Consumables: 2nd choice", "None")
	AssertStatus(game, "Gamepad bars: D-pad",
		"2 consumables · 2 empty slots|Found no usable Healthstone, bandage, scroll or elixir in your bags.")
end

function tests.buttons_set_to_none_need_no_reason()
	local game = Start({ 118, 2455 })
	game.choose("Consumables: Top", "None")
	game.choose("Consumables: Bottom", "None")
	AssertStatus(game, "Gamepad bars: D-pad", "2 consumables · 2 empty slots")
end

function tests.the_status_follows_the_bags_while_the_tooltip_shows()
	local game = Start({ 118 })
	game.choose("Consumables: 1st choice", "None")
	game.choose("Consumables: 3rd choice", "None")
	Hover(game, "Gamepad bars: D-pad")
	game.tooltip:Show()
	game.unloadedSpells = { [7] = true }
	game.bags = { 1251, 7 }
	game.fire("BAG_UPDATE_DELAYED")
	local first = {}
	game.tooltip.AddLine = function(self, text)
		table.insert(self.lines, text)
		table.insert(first, text)
	end
	game.runTimers()
	assert(first[1] == "4 still loading", first[1])
	assert(game.tooltip.lines[1] == "1 consumable · 3 empty slots", game.tooltip.lines[1])
	assert(game.tooltip.lines[2] == "Found no usable Healthstone, mana potion, healing potion, "
		.. "scroll or elixir in your bags.")
	game.tooltip:Hide()
	game.tooltip.lines = {}
	game.fire("BAG_UPDATE_DELAYED")
	game.runTimers()
	assert(#game.tooltip.lines == 0, "a hidden tooltip came back")
end

function tests.gab_consumables_lists_how_each_item_is_read()
	local game = Start({ 3012, 2456, 118, 7, 2455, 1251, 999, 998 }, function(game)
		game.class, game.items = "WARRIOR", setmetatable({
			[998] = { 5, "", 1, 5 }, [999] = { 0, "", 1, 5, hasNoSpell = true },
		}, { __index = ITEMS })
	end)
	game.unusableItems[1251] = true
	game.printed = {}
	local writes = game.writes
	SlashCmdList.GAMEPADAUTOBARS(" Consumables ")
	local expected = {
		"Gamepad Auto Bars: these consumables are in your bags.",
		"7 [item 7] · Subclass (8) · not recognized",
		"118 [item 118] · Subclass (1) · healing potion (Health and mana potions)",
		"998 [item 998] · Subclass (5) · still loading, try again soon",
		"999 [item 999] · Subclass (0) · not recognized, WoW gives no effect for it",
		"1251 [item 1251] · Subclass (7) · bandage (Combat items and bandages) · skipped, WoW says you can't use it",
		"2455 [item 2455] · Subclass (1) · mana potion (Health and mana potions) · skipped, not for your class",
		"2456 [item 2456] · Subclass (1) · healing potion (Health and mana potions), mana potion (Health and mana potions)",
		"3012 [item 3012] · Subclass (4) · scroll or elixir (Other) · skipped, needs level 20",
	}
	for index = 1, math.max(#expected, #game.printed) do
		assert(game.printed[index] == expected[index], tostring(game.printed[index]))
	end
	assert(game.opened == nil and game.writes == writes)
	game.bags, game.printed = {}, {}
	SlashCmdList.GAMEPADAUTOBARS("consumables")
	assert(#game.printed == 1 and game.printed[1]:find("no consumables", 1, true))
	for _, text in ipairs({ "", "potions" }) do
		game.opened = nil
		SlashCmdList.GAMEPADAUTOBARS(text)
		assert(game.opened == 7, text)
	end
end

return tests
