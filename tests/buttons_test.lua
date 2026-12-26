local wow = dofile("tests/wow.lua")
local tests = {}

function tests.binds_the_defaults()
	local game = wow.new()
	game.login()
	assert(game.bindings["CTRL-F11"] == "TARGETMOUSEOVER")
	assert(game.bindings["["] == "TARGETMOUSEOVER")
	assert(game.bindings["NUMPADMULTIPLY"] == "JUMP")
	assert(game.bindings["CTRL-F12"] == "TOGGLEWORLDMAP")
	assert(game.bindings["SHIFT-F12"] == "OPENALLBAGS")
end

function tests.waits_for_combat_to_end()
	local game = wow.new()
	game.inCombat = true
	game.login()
	assert(next(game.bindings) == nil)
	game.inCombat = false
	game.fire("PLAYER_REGEN_ENABLED")
	assert(game.bindings["["] == "TARGETMOUSEOVER")
end

function tests.travel_prefers_a_usable_mount_then_a_spell_then_auto_run()
	local game = wow.new()
	game.mounts = { 5 }
	game.login()
	assert(game.bindings["SHIFT-F11"] == "TOGGLEAUTORUN")
	game.travelSpell = 2645
	game.fire("SPELLS_CHANGED")
	assert(game.bindings["SHIFT-F11"] == "SPELL Spell 2645")
	game.level = 40
	game.fire("PLAYER_LEVEL_UP")
	assert(game.bindings["SHIFT-F11"] == "CLICK SteamSkillMapperMountButton")
	game.SteamSkillMapperMountButton.OnClick()
	assert(game.mounted)
end

function tests.a_button_switches_gamepad_mode_except_in_combat()
	local game = wow.new()
	game.login()
	assert(game.bindings["CTRL-SHIFT-F12"] == "CLICK SteamSkillMapperModeButton")
	local function Press()
		game.SteamSkillMapperModeButton.OnClick()
		return game.cvars.InputDeviceInterfaceStyle
	end
	assert(Press() == "0")
	assert(Press() == "1")
	game.inCombat = true
	assert(Press() == "1")
end

function tests.a_and_y_replace_wows_own_actions()
	local game = wow.new()
	game.login()
	local a, y = game.onScreen.ActionButton4, game.onScreen.ActionButton2
	assert(type(a.OnClick) == "function" and type(y.OnClick) == "function")
	y.SpecialActionIcon:SetAtlas("WoW's own icon")
	assert(y.icon == "gamepad-ability-icon-jump")
end

function tests.y_can_keep_wows_target_menu()
	local game = wow.new()
	game.login()
	game.choose("Y without a trigger", "Target menu (WoW's own)")
	assert(game.onScreen.ActionButton2.OnClick == "WoW's own")
	assert(game.bindings["NUMPADMULTIPLY"] == nil)
end

function tests.turns_off_use_on_click_only_once()
	local game = wow.new()
	game.login()
	assert(game.cvars.interactOnLeftClick == "0")
	game.cvars.interactOnLeftClick = "1"
	game.fire("SPELLS_CHANGED")
	assert(game.cvars.interactOnLeftClick == "1")
end

function tests.turns_off_use_on_click_again_after_wows_options_are_reset()
	local function Category(name)
		return { GetID = function() return 1 end, GetName = function() return name end }
	end
	for _, case in ipairs({
		{ "Settings.Defaulted", nil, "0" },
		{ "Settings.CategoryDefaulted", Category("Controls"), "0" },
		{ "Settings.CategoryDefaulted", Category("Audio"), "1" },
	}) do
		local game = wow.new()
		game.login()
		game.cvars.interactOnLeftClick = "1"
		game.trigger(case[1], case[2])
		assert(game.cvars.interactOnLeftClick == case[3], case[1])
	end
end

function tests.a_choice_changes_a_button_after_combat()
	local game = wow.new()
	game.cvars.InputDeviceInterfaceStyle = "0"
	game.login()
	game.inCombat = true
	game.choose("R4 (upper right back button)", "Bags")
	assert(game.bindings["CTRL-F12"] == "TOGGLEWORLDMAP")
	game.inCombat = false
	game.fire("PLAYER_REGEN_ENABLED")
	assert(game.bindings["CTRL-F12"] == "OPENALLBAGS")
end

local function ChangeOneOfEach(game)
	game.choose("LT + A, X, Y, B", "Action Bar 3")
	game.choose("Consumables: 1st choice", "Other items")
	game.choose("R4 (upper right back button)", "Bags")
	assert(SteamSkillMapperDB.sources.ltLetters == "BAR3")
	assert(SteamSkillMapperDB.consumableOrder[1] == "OTHER")
	assert(game.bindings["CTRL-F12"] == "OPENALLBAGS")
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
	assert(SteamSkillMapperDB.sources.ltLetters == "BAR2")
	assert(SteamSkillMapperDB.consumableOrder[1] == "POTIONS")
	assert(SteamSkillMapperDB.fill == true)
	assert(game.bindings["CTRL-F12"] == "TOGGLEWORLDMAP")
	for title, text in pairs(GetTexts(game)) do
		assert(texts[title] == text, title .. " shows " .. text)
	end
end

function tests.a_second_press_resets_the_options()
	local game = wow.new()
	game.login()
	local texts, button = GetTexts(game), game.option("All of these options")
	ChangeOneOfEach(game)
	game.tick("Fill the gamepad bars", false)
	button:OnClick()
	button:OnLeave()
	button:OnClick()
	assert(SteamSkillMapperDB.sources.ltLetters == "BAR3", "a press before leaving the button counted")
	button:OnClick()
	AssertDefaults(game, texts)
end

function tests.wows_reset_of_all_options_resets_ours()
	local game = wow.new()
	game.login()
	local texts = GetTexts(game)
	ChangeOneOfEach(game)
	game.page:OnDefault()
	AssertDefaults(game, texts)
end

function tests.every_dropdown_offers_its_default()
	local game = wow.new()
	game.login()
	for _, dropdown in ipairs(game.dropdowns()) do
		game.choose(dropdown.title, dropdown.text)
	end
	assert(#game.dropdowns() == 25, #game.dropdowns() .. " dropdowns")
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
	assert(SteamSkillMapperDB.sources.ltLetters == "BAR5")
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

function tests.records_blocked_actions_unless_unticked()
	local game = wow.new()
	game.login()
	assert(game.cvars.taintLog == "2")
	game.tick("Record blocked actions", false)
	assert(game.cvars.taintLog == "0")
end

function tests.the_slash_command_and_the_addon_menu_open_the_options()
	for _, name in ipairs({ "slash command", "addon menu" }) do
		local game = wow.new()
		game.login()
		local open = name == "addon menu" and SteamSkillMapper_OpenOptions or SlashCmdList.STEAMSKILLMAPPER
		game.inCombat = true
		open("SteamSkillMapper", "LeftButton")
		assert(game.opened == nil, name)
		game.inCombat = false
		open("SteamSkillMapper", "LeftButton")
		assert(game.opened == 7, name)
	end
end

return tests
