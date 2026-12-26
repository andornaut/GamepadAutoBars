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

function tests.the_slash_command_opens_the_options()
	local game = wow.new()
	game.login()
	game.inCombat = true
	SlashCmdList.STEAMSKILLMAPPER()
	assert(game.opened == nil)
	game.inCombat = false
	SlashCmdList.STEAMSKILLMAPPER()
	assert(game.opened == 7)
end

return tests
