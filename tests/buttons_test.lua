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
	local text
	repeat
		text = game.press("Y without a trigger")
	until text:find("Target menu") or text == "Jump"
	assert(text:find("Target menu"), "the choice is missing")
	assert(game.onScreen.ActionButton2.OnClick == "WoW's own")
	assert(game.bindings["NUMPADMULTIPLY"] == nil)
	assert(game.press("Y without a trigger") == "Nothing", "the choices do not wrap")
end

function tests.turns_off_use_on_click_only_once()
	local game = wow.new()
	game.login()
	assert(game.cvars.interactOnLeftClick == "0")
	game.cvars.interactOnLeftClick = "1"
	game.fire("SPELLS_CHANGED")
	assert(game.cvars.interactOnLeftClick == "1")
end

function tests.a_group_steps_through_its_sources()
	local game = wow.new()
	game.login()
	assert(game.press("LT + A, X, Y, B") == "Action Bar 3")
	assert(SteamSkillMapperCharDB.sources.ltLetters == "BAR3")
end

local function ChangeOneOfEach(game)
	game.press("LT + A, X, Y, B")
	game.press("1st choice")
	game.press("R4 (upper right back button)")
	assert(SteamSkillMapperCharDB.sources.ltLetters == "BAR3")
	assert(SteamSkillMapperCharDB.consumableOrder[1] ~= "POTIONS")
	assert(game.bindings["CTRL-F12"] == "OPENALLBAGS")
end

local function AssertDefaults(game, texts)
	assert(SteamSkillMapperCharDB.sources.ltLetters ~= "BAR3")
	assert(SteamSkillMapperCharDB.consumableOrder[1] == "POTIONS")
	assert(game.bindings["CTRL-F12"] == "TOGGLEWORLDMAP")
	for name, text in pairs(texts) do
		assert(game.options[name].text == text, name .. " shows " .. game.options[name].text)
	end
end

function tests.wows_defaults_reset_the_step_buttons_and_their_texts()
	local game = wow.new()
	game.login()
	local texts = {}
	for name, row in pairs(game.options) do
		texts[name] = row.text
	end
	ChangeOneOfEach(game)
	game.trigger("Settings.CategoryDefaulted", { GetID = function() return 8 end })
	assert(SteamSkillMapperCharDB.sources.ltLetters == "BAR3", "another category's defaults changed ours")
	game.trigger("Settings.CategoryDefaulted", { GetID = function() return 7 end })
	AssertDefaults(game, texts)
	ChangeOneOfEach(game)
	game.trigger("Settings.Defaulted")
	AssertDefaults(game, texts)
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
