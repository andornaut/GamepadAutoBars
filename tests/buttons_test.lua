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
		return { GetName = function() return name end }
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

function tests.a_dropdown_changes_a_button_after_combat()
	local game = wow.new()
	game.login()
	game.inCombat = true
	game.choose("R4 (upper right back button)", "Bags")
	assert(game.bindings["CTRL-F12"] == "TOGGLEWORLDMAP")
	game.inCombat = false
	game.fire("PLAYER_REGEN_ENABLED")
	assert(game.bindings["CTRL-F12"] == "OPENALLBAGS")
end

-- WoW's Defaults button sets the default of each setting.
function tests.every_dropdown_offers_its_default()
	local game = wow.new()
	game.login()
	local count = 0
	for name, dropdown in pairs(game.dropdowns) do
		local isOffered = false
		for _, choice in ipairs(dropdown.getChoices()) do
			isOffered = isOffered or choice.value == dropdown.setting.default
		end
		assert(isOffered, name)
		count = count + 1
	end
	assert(count == 17, count .. " dropdowns")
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
