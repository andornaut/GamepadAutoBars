local wow = dofile("tests/wow.lua")
local BAR1, BAR2, BAR3, BAR4, BAR6 = 1, 61, 49, 25, 145
local TOTEMS = 133

-- First gamepad slot of each group's bar, then the slot order of its letters and D-pad.
local LAYERS = { none = 0, LT = 4, RT = 12, both = 20 }
local LETTERS, DPAD = { 8, 5, 6, 7 }, { 2, 3, 4, 1 }

local function put(game, first, ...)
	for index, action in pairs({ ... }) do
		if action then
			game.actions[first + index - 1] = type(action) == "table" and action or { "spell", action }
		end
	end
end

-- Lists a group as text, such as "11 12 item:5 -".
local function group(game, layer, positions, first)
	local found = {}
	for _, position in ipairs(positions) do
		local action = game.actions[(first or wow.GAMEPAD_SLOT + LAYERS[layer]) + position - 1]
		table.insert(found, not action and "-" or action[1] == "spell" and tostring(action[2])
			or action[1] .. ":" .. tostring(action[2]))
	end
	return table.concat(found, " ")
end

local function equal(actual, expected)
	if actual ~= expected then
		error(("got '%s', expected '%s'"):format(tostring(actual), tostring(expected)), 2)
	end
end

local function change(game, action)
	action()
	game.fire("ACTIONBAR_SLOT_CHANGED", 1)
	game.runTimers()
end

local tests = {}

function tests.fills_letters_then_dpad_without_gaps()
	local game = wow.new()
	put(game, BAR1, 11, false, 13, 14, false, { "macro", "Heal" }, { "flyout", 262 }, false, 19)
	put(game, BAR2, false, 62)
	game.login()
	equal(group(game, "RT", LETTERS), "11 13 14 macro:Heal")
	equal(group(game, "RT", DPAD), "flyout:262 19 - -")
	equal(group(game, "LT", LETTERS), "62 - - -")
end

function tests.writes_nothing_when_nothing_changed()
	local game = wow.new()
	put(game, BAR1, 11, { "macro", "Heal" }, { "item", 404 }, { "companion", 1 })
	local ns = game.login()
	game.writes = 0
	ns.ScheduleSync()
	game.runTimers()
	equal(game.writes, 0)
end

function tests.reports_an_action_that_cannot_be_copied_once()
	local game = wow.new()
	put(game, BAR1, { "companion", 1 }, 12)
	local ns = game.login()
	ns.ScheduleSync()
	game.runTimers()
	equal(group(game, "RT", LETTERS), "- 12 - -")
	local reports = 0
	for _, text in ipairs(game.printed) do
		reports = reports + (text:find("cannot be copied") and 1 or 0)
	end
	equal(reports, 1)
end

function tests.waits_for_bars_to_load()
	local game = wow.new()
	game.actions[wow.GAMEPAD_SLOT] = { "spell", 5 }
	game.login()
	equal(game.writes, 0)
end

function tests.waits_for_combat_and_a_held_action()
	local game = wow.new()
	game.inCombat = true
	put(game, BAR1, 11)
	game.login()
	equal(game.writes, 0)
	game.inCombat, game.cursor = false, { "spell", 1 }
	game.fire("PLAYER_REGEN_ENABLED")
	game.runTimers()
	equal(game.writes, 0)
	game.cursor = nil
	game.fire("CURSOR_CHANGED")
	game.runTimers()
	equal(group(game, "RT", LETTERS), "11 - - -")
end

function tests.ignores_its_own_changes()
	local game = wow.new()
	put(game, BAR1, 11)
	game.login()
	game.actions[BAR1] = { "spell", 12 }
	game.fire("ACTIONBAR_SLOT_CHANGED", wow.GAMEPAD_SLOT)
	game.runTimers()
	equal(group(game, "RT", LETTERS), "11 - - -")
end

function tests.totems_keep_their_buttons_and_bar_3_fills_the_rest()
	local game = wow.new()
	game.hasTotems = true
	put(game, TOTEMS, 3599, 8154, false, 36)
	put(game, BAR3, 8154, 50, 51)
	game.login()
	equal(group(game, "both", LETTERS), "3599 8154 50 36")
end

function tests.forms_come_before_travel_form()
	local game = wow.new()
	game.forms = { 5487, 783, 768 }
	put(game, BAR3, 50, 51)
	game.login()
	equal(group(game, "both", LETTERS), "5487 768 783 50")
end

local function withProfessions(game)
	game.professions = { 1, nil, 2 }
	game.book = {
		[11] = { spellID = 500, name = "Cooking" },
		[21] = { spellID = 501, name = "Bait and Tackle" },
		[22] = { spellID = 502, name = "Fishing" },
	}
	game.spells = { [502] = { range = 20 } }
end

function tests.trade_skills_and_items_can_be_skipped()
	local game = wow.new()
	withProfessions(game)
	game.items[77] = { 5, "", 1 }
	put(game, BAR4, 500, { "item", 77 }, 27, 502)
	game.login()
	equal(group(game, "both", DPAD), "item:77 27 - -")
	change(game, function() SteamSkillMapperCharDB.skipItems = true end)
	equal(group(game, "both", DPAD), "27 - - -")
	change(game, function() SteamSkillMapperCharDB.skipTrade, SteamSkillMapperCharDB.skipItems = false, false end)
	equal(group(game, "both", DPAD), "500 item:77 27 502")
end

function tests.trade_skills_put_actions_before_windows()
	local game = wow.new()
	withProfessions(game)
	put(game, BAR1, 11)
	game.login()
	change(game, function() SteamSkillMapperCharDB.sources.ltLetters = "TRADE" end)
	equal(group(game, "LT", LETTERS), "502 500 501 -")
end

function tests.groups_can_use_other_bars_or_be_left_alone()
	local game = wow.new()
	put(game, BAR1, 11, 12, 13, 14, 15)
	put(game, BAR6, 146)
	game.login()
	change(game, function() SteamSkillMapperCharDB.sources.rtDpad = "BAR6" end)
	equal(group(game, "RT", DPAD), "146 - - -")
	change(game, function() SteamSkillMapperCharDB.sources.rtDpad, game.actions[BAR6] = "MANUAL", nil end)
	equal(group(game, "RT", DPAD), "146 - - -")
end

function tests.a_stance_bar_replaces_rt()
	local game = wow.new()
	put(game, BAR1, 11)
	put(game, 73, 73, 74)
	game.stanceBar = 7
	game.login()
	equal(group(game, nil, LETTERS, wow.STANCE_SLOT), "73 74 - -")
	equal(group(game, "RT", LETTERS), "11 - - -")
	equal(game.cvars.GamepadStanceBarOverride, "3")
end

function tests.restore_puts_the_earlier_bars_back()
	local game = wow.new()
	put(game, BAR1, 11)
	local slot = wow.GAMEPAD_SLOT + LAYERS.RT + 7
	game.actions[slot] = { "spell", 999 }
	game.login()
	equal(game.actions[slot][2], 11)
	game.press("Earlier gamepad bars")
	equal(game.actions[slot][2], 999)
	equal(SteamSkillMapperCharDB.sync, false)
	equal(next(SteamSkillMapperCharDB.backup), nil)
	equal(game.cvars.GamepadStanceBarOverride, "1")
end

local ITEMS = {
	[118] = { 1, "Restores 70 to 90 health.", 5 },
	[929] = { 1, "Restores 280 to 360 health.", 12 },
	[3928] = { 1, "Restores 1,050 to 1,750 health.", 45 },
	[2455] = { 1, "Restores 140 to 180 mana.", 5 },
	[1251] = { 7, "Heals 66 damage over 6 sec.", 0 },
	[5512] = { 0, "Instantly restores 100 life.", 1 },
	[4540] = { 5, "Restores 61 health over 18 sec. Must remain seated while eating.", 1 },
	[159] = { 5, "Restores 151 mana over 18 sec. Must remain seated while drinking.", 1 },
	[9] = { 2, "Increases maximum health by 50 for 60 min.", 1 },
	[3012] = { 4, "Increases the target's Agility by 5 for 30 min.", 10 },
	[7] = { 8, "Throws a snowball.", 1 },
}

local function consumables(level, bags, presses)
	local game = wow.new()
	game.items, game.bags, game.level = ITEMS, bags, level
	put(game, BAR1, 11)
	game.login()
	for _, option in ipairs(presses or {}) do
		game.press(option)
	end
	return (group(game, "none", DPAD):gsub("item:", ""))
end

-- Results list D-pad up, right, down and left.
function tests.dpad_puts_potions_at_the_sides_food_on_top_and_drink_below()
	equal(consumables(14, { 118, 929, 2455, 4540, 159, 9 }), "4540 2455 159 929")
end

function tests.dpad_prefers_a_bandage_to_food()
	equal(consumables(14, { 929, 1251, 2455, 4540, 159 }), "1251 2455 159 929")
	equal(consumables(14, { 1251, 2455, 4540, 159 }), "4540 2455 159 1251")
end

function tests.dpad_skips_items_above_the_level_and_weaker_potions()
	equal(consumables(5, { 118, 929 }), "- - - 118")
	equal(consumables(60, { 118, 3928, 1251, 5512, 4540 }), "5512 1251 4540 3928")
	equal(consumables(14, {}), "- - - -")
end

function tests.dpad_fills_what_is_left_with_scrolls_and_elixirs_then_other_items()
	equal(consumables(14, { 7, 3012, 929 }), "3012 7 - 929")
end

function tests.dpad_follows_the_chosen_order_of_groups()
	local bags = { 929, 1251, 2455, 4540, 159, 3012 }
	-- The 2nd choice becomes food and drink, so nothing chooses bandages.
	equal(consumables(14, bags, { "2nd choice" }), "4540 2455 159 929")
	-- The 1st choice becomes scrolls and elixirs, so nothing chooses potions.
	equal(consumables(14, bags, { "1st choice", "1st choice", "1st choice" }), "3012 4540 159 1251")
end

return tests
