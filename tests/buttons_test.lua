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
	game.choose("Consumables, 1st choice", "Other items")
	game.choose("R4 (upper right back button)", "Bags")
	assert(SteamSkillMapperDB.sources.ltLetters == "BAR3")
	assert(SteamSkillMapperDB.consumableOrder[1] == "OTHER")
	assert(game.bindings["CTRL-F12"] == "OPENALLBAGS")
end

local function AssertDefaults(game, texts)
	assert(SteamSkillMapperDB.sources.ltLetters == "BAR2")
	assert(SteamSkillMapperDB.consumableOrder[1] == "POTIONS")
	assert(game.bindings["CTRL-F12"] == "TOGGLEWORLDMAP")
	for name, text in pairs(texts) do
		assert(game.options[name].text == text, name .. " shows " .. game.options[name].text)
	end
end

function tests.wows_defaults_reset_the_choices_and_their_texts()
	local game = wow.new()
	game.login()
	local texts = {}
	for name, row in pairs(game.options) do
		texts[name] = row.text
	end
	local function Category(id)
		return { GetID = function() return id end, GetName = function() return "" end }
	end
	ChangeOneOfEach(game)
	game.trigger("Settings.CategoryDefaulted", Category(8))
	assert(SteamSkillMapperDB.sources.ltLetters == "BAR3", "another category's defaults changed ours")
	game.trigger("Settings.CategoryDefaulted", Category(7))
	AssertDefaults(game, texts)
	ChangeOneOfEach(game)
	game.trigger("Settings.Defaulted")
	AssertDefaults(game, texts)
end

function tests.every_choice_offers_its_default()
	local game = wow.new()
	game.class = "HUNTER" -- Shows the pet commands
	game.login()
	local count = 0
	for name, row in pairs(game.options) do
		game.choose(name, row.text)
		count = count + 1
	end
	assert(count == 28, count .. " choices")
end

function tests.right_click_goes_back_and_ends_with_the_row()
	local game = wow.new()
	game.login()
	local row = game.options["LT + A, X, Y, B"]
	local first = row.text
	row.show()
	assert(row.clicks == "LeftButtonUp RightButtonUp")
	row.onClick(row.Button, "LeftButton")
	assert(row.text ~= first)
	row.onClick(row.Button, "RightButton")
	assert(row.text == first)
	local seen = 0
	repeat
		row.onClick(row.Button, "RightButton")
		seen = seen + 1
	until row.text == first or seen > 50
	assert(seen > 1 and seen <= 50, "going back does not wrap around")
	row.hide()
	assert(row.clicks == "LeftButtonUp")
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
