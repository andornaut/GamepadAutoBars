local wow = dofile("tests/wow.lua")
local BAR1, BAR2, BAR3, BAR4, BAR6 = 1, 61, 49, 25, 145
local TOTEMS = 133

-- Storage offsets omit the four reserved letters on the unmodified layer.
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

local function printed(game, text)
	return table.concat(game.printed, "\n"):find(text, 1, true) ~= nil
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
	ns.ScheduleUpdate()
	game.runTimers()
	equal(game.writes, 0)
end

function tests.reports_an_action_that_cannot_be_copied_once()
	local game = wow.new()
	put(game, BAR1, { "companion", 1 }, 12)
	local ns = game.login()
	ns.ScheduleUpdate()
	game.runTimers()
	equal(group(game, "RT", LETTERS), "- 12 - -")
	local reports = 0
	for _, text in ipairs(game.printed) do
		reports = reports + (text:find("does not allow") and 1 or 0)
	end
	equal(reports, 1)
end

function tests.waits_for_bars_to_load()
	local game = wow.new()
	game.actions[wow.GAMEPAD_SLOT] = { "spell", 5 }
	game.login()
	equal(game.writes, 0)
end

function tests.clearing_the_last_action_still_allows_updates_and_restoration()
	local game = wow.new()
	put(game, BAR1, 11)
	put(game, wow.GAMEPAD_SLOT + LAYERS.RT + 7, 999)
	game.login()
	change(game, function() game.actions[BAR1] = nil end)
	equal(group(game, "RT", LETTERS), "- - - -")
	game.tick("Enable automatic gamepad bars", false)
	equal(group(game, "RT", LETTERS), "999 - - -")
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

function tests.rows_have_no_fallback_by_default()
	local game = wow.new()
	put(game, BAR3, 50, 51)
	game.login()
	equal(group(game, "both", LETTERS), "- - - -")
	for _, fallback in pairs(GamepadAutoBarsDB.fallbacks) do
		equal(fallback, "NONE")
	end
end

function tests.totems_keep_their_buttons_and_a_fallback_fills_the_rest()
	local game = wow.new()
	GamepadAutoBarsDB = { fallbacks = { bothLetters = "BAR3" } }
	game.hasTotems = true
	put(game, TOTEMS, 3599, 8154, false, 36)
	put(game, BAR3, 8154, 50, 51)
	game.login()
	equal(group(game, "both", LETTERS), "3599 8154 50 36")
end

function tests.a_totem_fallback_skips_unlearned_elements()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { bothLetters = "NONE" }, fallbacks = { rtLetters = "CLASS" } }
	game.hasTotems = true
	put(game, TOTEMS, false, 8154, false, 36)
	put(game, BAR1, 11, 12)
	game.login()
	equal(group(game, "RT", LETTERS), "11 12 8154 36")
end

function tests.a_fallback_fills_empty_buttons_with_what_no_group_shows()
	local game = wow.new()
	put(game, BAR1, 11, 12, 13, 14, 15)
	put(game, BAR2, 61, 62, 63, 64, 65, 66)
	game.login()
	game.choose("RT + D-pad, then", "Action Bar 2")
	equal(group(game, "RT", DPAD), "15 65 66 -")
	equal(group(game, "LT", LETTERS), "61 62 63 64")
	game.choose("RT + D-pad, then", "Action Bar 1")
	equal(group(game, "RT", DPAD), "15 - - -")
end

function tests.a_fallback_fills_the_places_of_missing_commands()
	local game = wow.new()
	put(game, BAR1, 11)
	put(game, BAR4, 25, 26)
	game.login()
	game.choose("Commands: Right", "None")
	game.choose("LT + D-pad, then", "Action Bar 4")
	game.choose("LT + RT + D-pad", "None")
	equal(group(game, "LT", DPAD), "macro:Party 1 25 macro:Self macro:Last Target")
	game.choose("LT + D-pad, then", "Commands")
	equal(group(game, "LT", DPAD), "macro:Party 1 - macro:Self macro:Last Target")
end

function tests.a_fallback_repeats_an_action_only_from_bar_to_bar()
	local game = wow.new()
	game.forms = { 5487, 768 }
	put(game, BAR1, 11)
	put(game, BAR2, 768, 11, 61)
	game.login()
	game.choose("LT + A, X, Y, B", "None")
	game.choose("RT + D-pad, then", "Action Bar 2")
	equal(group(game, "RT", DPAD), "11 61 - -")
	game.choose("RT + D-pad", "Class abilities")
	game.choose("LT + RT + A, X, Y, B", "None")
	equal(group(game, "RT", DPAD), "5487 768 11 61")
end

function tests.a_group_that_is_left_alone_has_no_fallback()
	local game = wow.new()
	put(game, BAR1, 11)
	put(game, BAR6, 146)
	game.login()
	game.choose("LT + D-pad, then", "Action Bar 6")
	assert(game.option("LT + D-pad, then").enabled)
	game.choose("LT + D-pad", "Leave as it is")
	assert(not game.option("LT + D-pad, then").enabled)
	assert(GamepadAutoBarsDB.fallbacks.ltDpad == "BAR6")
end

-- The form's bar replaces only the RT bar. What the other groups show must not appear there too.
function tests.a_fallback_in_a_form_takes_what_the_other_groups_leave()
	local game = wow.new()
	GamepadAutoBarsDB = { fallbacks = { rtLetters = "BAR2" } }
	put(game, BAR1, 11, 12, 13, 14)
	put(game, 73, 91)
	put(game, BAR2, 61, 62, 63, 64, 65, 66)
	game.stanceBar = 7
	game.login()
	equal(group(game, nil, LETTERS, wow.STANCE_SLOT), "91 65 66 -")
end

function tests.forms_come_before_travel_form()
	local game = wow.new()
	GamepadAutoBarsDB = { fallbacks = { bothLetters = "BAR3" } }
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
	equal(group(game, "both", DPAD), "27 - - -")
	change(game, function() GamepadAutoBarsDB.skipItems = false end)
	equal(group(game, "both", DPAD), "item:77 27 - -")
	change(game, function() GamepadAutoBarsDB.skipTrade, GamepadAutoBarsDB.skipItems = false, false end)
	equal(group(game, "both", DPAD), "500 item:77 27 502")
end

function tests.trade_skills_put_actions_before_windows()
	local game = wow.new()
	withProfessions(game)
	put(game, BAR1, 11)
	game.login()
	change(game, function() GamepadAutoBarsDB.sources.ltLetters = "TRADE" end)
	equal(group(game, "LT", LETTERS), "502 500 501 -")
end

function tests.trade_skills_that_wow_does_not_allow_now_come_last()
	local game = wow.new()
	withProfessions(game)
	put(game, BAR1, 11)
	game.unusable = { [502] = true, [500] = "power" }
	game.login()
	change(game, function() GamepadAutoBarsDB.sources.ltLetters = "TRADE" end)
	equal(group(game, "LT", LETTERS), "500 501 502 -")
	game.unusable = {}
	game.fire("BAG_UPDATE_DELAYED") -- The fishing pole leaves the bag
	game.runTimers()
	equal(group(game, "LT", LETTERS), "502 500 501 -")
end

function tests.groups_can_use_other_bars_or_be_left_alone()
	local game = wow.new()
	put(game, BAR1, 11, 12, 13, 14, 15)
	put(game, BAR6, 146)
	game.login()
	change(game, function() GamepadAutoBarsDB.sources.rtDpad = "BAR6" end)
	equal(group(game, "RT", DPAD), "146 - - -")
	change(game, function() GamepadAutoBarsDB.sources.rtDpad, game.actions[BAR6] = "MANUAL", nil end)
	equal(group(game, "RT", DPAD), "146 - - -")
	game.choose("RT + D-pad", "None")
	equal(group(game, "RT", DPAD), "- - - -")
end

local ASSIST_PICTURE = "Interface\\AddOns\\GamepadAutoBars\\Commands\\Assist"

function tests.commands_become_macros_once()
	local game = wow.new()
	put(game, BAR1, 11)
	GamepadAutoBarsDB = { sources = { ltDpad = "BAR2" } }
	game.login()
	equal(#game.macros, 1)
	game.choose("LT + D-pad", "Commands")
	equal(group(game, "LT", DPAD), "macro:Party 1 macro:Assist macro:Self macro:Last Target")
	game.fire("ACTIONBAR_SLOT_CHANGED", 1)
	game.runTimers()
	equal(#game.macros, 5)
end

function tests.commands_update_their_macros_unless_edited()
	local OLD, MINE, QUESTION_MARK, OURS = 1, 2, 134400, "ours"
	for name, case in pairs({
		-- The macro, what the add-on last gave it, and the icon and text to expect.
		["from an older version"] = { { OLD, "/old" }, { OLD, "/old" }, { OURS, "/assist" } },
		["with an edited text"] = { { OLD, "/mine" }, { OLD, "/old" }, { OLD, "/mine" } },
		["with an edited icon"] = { { MINE, "/old" }, { OLD, "/old" }, { MINE, "/old" } },
		["that the add-on did not make"] = { { OLD, "/old" }, nil, { OLD, "/old" } },
		["with the number of an earlier start"] = { { -50, "/assist" }, { -60, "/assist" }, { OURS, "/assist" } },
		["with a question mark"] = { { QUESTION_MARK, "/assist" }, { -60, "/assist" }, { OURS, "/assist" } },
		["without a record, as on another computer"] = { { -50, "/assist" }, nil, { OURS, "/assist" } },
		["with an own text and no record"] = { { -50, "/mine" }, nil, { -50, "/mine" } },
		["with an own icon and no record"] = { { MINE, "/assist" }, nil, { MINE, "/assist" } },
		["without an icon"] = { { nil, "/assist" }, { -60, "/assist" }, { OURS, "/assist" } },
	}) do
		local game = wow.new()
		put(game, BAR1, 11)
		local macro, last, expected = case[1], case[2], case[3]
		table.insert(game.macros, { name = "Assist", icon = macro[1], text = macro[2] })
		GamepadAutoBarsDB = { macros = { Assist = last and { icon = last[1], text = last[2] } } }
		game.login()
		local _, newIcon, newText = GetMacroInfo("Assist")
		local icon = expected[1] == OURS and game.fileIDs[ASSIST_PICTURE] or expected[1]
		equal(name .. " " .. newIcon .. newText, name .. " " .. icon .. expected[2] .. "\n")
	end
end

function tests.a_picture_that_wow_does_not_know_yet_is_a_question_mark()
	local game = wow.new()
	put(game, BAR1, 11)
	game.fileIDs[ASSIST_PICTURE] = false
	game.login()
	equal(select(2, GetMacroInfo("Assist")), 134400)
end

function tests.pet_commands_repeat_in_the_same_places_only_for_hunters_and_warlocks()
	for class, hasPet in pairs({ HUNTER = true, WARLOCK = true, SHAMAN = false }) do
		local game = wow.new()
		local function check(positions, commands)
			local expected = hasPet and commands or "- - - -"
			equal(class .. " " .. group(game, "LT", positions), class .. " " .. expected)
		end
		game.class = class
		put(game, BAR1, 11)
		game.login()
		game.choose("LT + D-pad", "Pet commands")
		check(DPAD, "macro:Pet Follow macro:Pet Assist macro:Pet Stay macro:Pet Attack")
		game.choose("Pet commands: Top", "Pet passive")
		equal(GamepadAutoBarsDB.petCommands[1], "Pet Passive")
		game.choose("LT + A, X, Y, B", "Pet commands")
		check(LETTERS, "macro:Pet Stay macro:Pet Attack macro:Pet Passive macro:Pet Assist")
		check(DPAD, "macro:Pet Passive macro:Pet Assist macro:Pet Stay macro:Pet Attack")
	end
end

function tests.commands_stay_at_their_places()
	local game = wow.new()
	put(game, BAR1, 11)
	game.login()
	game.choose("Commands: Top", "Follow target")
	game.choose("Commands: Right", "None")
	equal(group(game, "LT", DPAD), "macro:Follow - macro:Self macro:Last Target")
	-- A, X, Y, B are the bottom, left, top and right button. A second group shows the same commands.
	game.choose("LT + A, X, Y, B", "Commands")
	equal(group(game, "LT", LETTERS), "macro:Self macro:Last Target macro:Follow -")
	equal(group(game, "LT", DPAD), "macro:Follow - macro:Self macro:Last Target")
end

function tests.options_say_only_in_other_languages_that_items_may_be_missing()
	for locale, expected in pairs({ enUS = false, enGB = false, deDE = true }) do
		local game = wow.new()
		game.locale = locale
		game.login()
		equal(game.hasText("may not recognize every item"), expected)
	end
end

-- WoW cuts off longer names, and the add-on would then not find its own macro.
function tests.command_names_fit_in_a_macro_name()
	local ns = wow.new().login()
	for _, choices in ipairs({ ns.COMMANDS, ns.PET_COMMANDS }) do
		for _, choice in ipairs(choices) do
			assert(#choice[1] <= 16, choice[1])
		end
	end
end

function tests.every_command_has_its_picture()
	local game = wow.new()
	put(game, BAR1, 11)
	local ns = game.login()
	for _, choice in ipairs(ns.COMMANDS) do
		game.choose("Commands: Top", choice[2])
		if choice[1] ~= "NONE" then
			local path = "GamepadAutoBars/Commands/" .. choice[1]:gsub(" ", "")
			local file = assert(io.open(path .. ".tga"))
			file:close()
			local _, icon = GetMacroInfo(choice[1])
			equal(icon, assert(game.fileIDs["Interface\\AddOns\\" .. path:gsub("/", "\\")], path))
		end
	end
	equal(#game.macros, #ns.COMMANDS) -- None has no macro, and Heal is not ours
end

function tests.commands_wait_until_macros_are_loaded()
	local game = wow.new()
	put(game, BAR1, 11)
	game.macros = {}
	C_Timer.After(3, function() table.insert(game.macros, { name = "Assist", text = "/assist" }) end)
	game.login()
	equal(group(game, "LT", DPAD), "macro:Party 1 macro:Assist macro:Self macro:Last Target")
	equal(#game.macros, 4)
end

function tests.a_full_macro_list_leaves_commands_empty()
	local game = wow.new()
	put(game, BAR1, 11)
	for index = 2, 120 do
		game.macros[index] = { name = "Macro " .. index }
	end
	game.login()
	game.choose("LT + D-pad", "Commands")
	equal(group(game, "LT", DPAD), "- - - -")
	equal(#game.macros, 120)
	assert(table.concat(game.printed):find("macro list is full", 1, true))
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

function tests.turning_off_automatic_bars_puts_the_earlier_bars_back()
	local game = wow.new()
	put(game, BAR1, 11)
	local slot = wow.GAMEPAD_SLOT + LAYERS.RT + 7
	game.actions[slot] = { "spell", 999 }
	game.login()
	equal(game.actions[slot][2], 11)
	game.tick("Enable automatic gamepad bars", false)
	equal(game.actions[slot][2], 999)
	equal(next(GamepadAutoBarsCharDB.backup), nil)
	equal(game.cvars.GamepadStanceBarOverride, "1")
	game.tick("Enable automatic gamepad bars", true)
	equal(game.actions[slot][2], 11)
end

function tests.options_apply_to_every_character_but_each_gets_its_own_bars_back()
	local game = wow.new()
	put(game, BAR1, 11)
	put(game, BAR6, 146)
	local slot = wow.GAMEPAD_SLOT + LAYERS.RT + 7
	game.actions[slot] = { "spell", 999 }
	GamepadAutoBarsDB = { sources = { ltLetters = "BAR6" } }
	game.login()
	equal(group(game, "LT", LETTERS), "146 - - -")
	local account = GamepadAutoBarsDB

	local other = wow.new()
	put(other, BAR1, 21)
	other.actions[slot] = { "spell", 888 }
	GamepadAutoBarsDB = account
	other.login()
	equal(GamepadAutoBarsDB.sources.ltLetters, "BAR6")
	equal(other.actions[slot][2], 21)
	other.tick("Enable automatic gamepad bars", false)
	equal(other.actions[slot][2], 888)
end

function tests.turning_off_automatic_bars_waits_for_combat_to_end_and_for_item_data()
	local game = wow.new()
	put(game, BAR1, 11)
	local slot = wow.GAMEPAD_SLOT + LAYERS.RT + 7
	game.actions[slot] = { "item", 5 }
	game.login()
	game.inCombat = true
	game.tick("Enable automatic gamepad bars", false)
	equal(game.actions[slot][2], 11)
	game.inCombat = false
	game.unloadedItems = { [5] = { 0, "", 1 } }
	game.fire("PLAYER_REGEN_ENABLED")
	game.runTimers()
	equal(game.actions[slot][2], 5)
	equal(next(GamepadAutoBarsCharDB.backup), nil)
end

function tests.turning_off_automatic_bars_gives_up_on_an_action_that_no_longer_exists()
	local game = wow.new()
	put(game, BAR1, 11)
	local slot = wow.GAMEPAD_SLOT + LAYERS.RT + 7
	game.actions[slot] = { "item", 5 }
	game.login()
	game.tick("Enable automatic gamepad bars", false)
	equal(game.actions[slot], nil)
	equal(next(GamepadAutoBarsCharDB.backup), nil)
end

function tests.turning_off_automatic_bars_waits_until_macros_are_loaded()
	local game = wow.new()
	put(game, BAR1, 11)
	local slot = wow.GAMEPAD_SLOT + LAYERS.RT + 7
	game.actions[slot] = { "spell", 11 }
	GamepadAutoBarsDB = { autoBars = false }
	GamepadAutoBarsCharDB = { backup = { [slot] = { kind = "macro", id = 5, macro = "Heal" } } }
	local macros = game.macros
	game.macros = {}
	C_Timer.After(3, function() game.macros = macros end)
	game.login()
	equal(group(game, "RT", LETTERS), "macro:Heal - - -")
	equal(next(GamepadAutoBarsCharDB.backup), nil)
end

function tests.turning_off_automatic_bars_restores_the_form_bar_setting_without_any_filled_group()
	local game = wow.new()
	put(game, BAR1, 11)
	GamepadAutoBarsDB = { sources = {} }
	for _, id in ipairs({ "dpad", "rtLetters", "rtDpad", "ltLetters", "ltDpad", "bothLetters", "bothDpad" }) do
		GamepadAutoBarsDB.sources[id] = "MANUAL"
	end
	game.login()
	equal(game.cvars.GamepadStanceBarOverride, "3")
	game.tick("Enable automatic gamepad bars", false)
	equal(game.cvars.GamepadStanceBarOverride, "1")
end

function tests.turning_off_automatic_bars_leaves_alone_what_is_left_as_it_is()
	local game = wow.new()
	put(game, BAR1, 11)
	put(game, BAR2, 61)
	put(game, 73, 91)
	game.stanceBar = 7
	local rt, lt = wow.GAMEPAD_SLOT + LAYERS.RT + 7, wow.GAMEPAD_SLOT + LAYERS.LT + 7
	game.actions[rt], game.actions[lt], game.actions[wow.STANCE_SLOT + 7] = { "spell", 1 }, { "spell", 2 }, { "spell", 3 }
	game.login()
	game.choose("RT + A, X, Y, B", "Leave as it is")
	game.actions[rt], game.actions[wow.STANCE_SLOT + 7] = { "spell", 4 }, { "spell", 5 }
	game.stanceBar = nil -- Leaving the form does not matter
	game.tick("Enable automatic gamepad bars", false)
	equal(game.actions[rt][2], 4)
	equal(game.actions[wow.STANCE_SLOT + 7][2], 5)
	equal(game.actions[lt][2], 2)
	equal(next(GamepadAutoBarsCharDB.backup), nil)
	-- Filled again, the group puts back what the user had arranged.
	game.tick("Enable automatic gamepad bars", true)
	equal(game.actions[rt][2], 4)
	game.choose("RT + A, X, Y, B", "Action Bar 1")
	equal(game.actions[rt][2], 11)
	game.tick("Enable automatic gamepad bars", false)
	equal(game.actions[rt][2], 4)
end

-- Lists the first slots of a normal bar.
local function bar(game, first, count)
	local positions = {}
	for position = 1, count do
		positions[position] = position
	end
	return group(game, nil, positions, first)
end

-- Moves actions between gamepad buttons as WoW's editor does. Each move is { layer, position, layer, position }.
local function edit(game, ...)
	local moves = { ... }
	game.edit(function()
		for _, move in ipairs(moves) do
			local from = wow.GAMEPAD_SLOT + LAYERS[move[1]] + move[2] - 1
			local to = move[3] and wow.GAMEPAD_SLOT + LAYERS[move[3]] + move[4] - 1
			local held = game.actions[from]
			game.actions[from] = to and game.actions[to] or nil
			if to then
				game.actions[to] = held
			end
		end
	end)
end

local A, X, Y, B, LEFT = LETTERS[1], LETTERS[2], LETTERS[3], LETTERS[4], DPAD[4]

function tests.editor_swap_reorders_the_normal_bar_in_place()
	local game = wow.new()
	put(game, BAR1, 11, false, 12, { "companion", 1 }, 13)
	game.login()
	edit(game, { "RT", A, "RT", B })
	equal(bar(game, BAR1, 6), "13 - 12 companion:1 11 -")
	equal(group(game, "RT", LETTERS), "13 12 - 11")
end

function tests.editor_move_to_an_empty_button_closes_the_gap()
	local game = wow.new()
	put(game, BAR1, 11, 12, 13, 14)
	game.login()
	edit(game, { "RT", A, "RT", LEFT })
	equal(bar(game, BAR1, 5), "12 13 14 11 -")
	equal(group(game, "RT", LETTERS), "12 13 14 11")
	equal(group(game, "RT", DPAD), "- - - -")
end

function tests.editor_move_between_bars_moves_later_actions_along()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { ltDpad = "BAR2" } }
	put(game, BAR1, 11, 12, 13)
	put(game, BAR2, 61, 62)
	game.login()
	edit(game, { "RT", A, "LT", Y })
	equal(bar(game, BAR1, 4), "- 12 13 -")
	equal(bar(game, BAR2, 4), "61 62 11 -")
	edit(game, { "RT", X, "LT", LEFT })
	equal(group(game, "LT", LETTERS), "61 62 11 13")
end

function tests.editor_move_to_a_bar_with_a_full_end_moves_as_little_as_possible()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { ltDpad = "BAR2" } }
	put(game, BAR1, 11)
	put(game, BAR2, false, 61)
	put(game, BAR2 + 11, 62)
	game.login()
	edit(game, { "RT", A, "LT", LEFT })
	equal(bar(game, BAR2, 12), "- 61 - - - - - - - - 62 11")
end

function tests.editor_keeps_actions_that_the_gamepad_does_not_show()
	local game = wow.new()
	put(game, BAR1, 1, 2, 3, 4, 5, 6, 7, 8, 9, { "item", 5 })
	game.items = { [5] = { 0, "", 1 } }
	game.login()
	edit(game, { "RT", A })
	equal(bar(game, BAR1, 10), "- 2 3 4 5 6 7 8 9 item:5")
	equal(group(game, "RT", LETTERS), "2 3 4 5")
end

function tests.editor_changes_that_would_lose_an_action_are_undone()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { ltDpad = "BAR2" } }
	put(game, BAR1, 11, 12)
	game.login()
	edit(game, { "RT", A, "none", LEFT })
	equal(bar(game, BAR1, 3), "11 12 -")
	equal(group(game, "RT", LETTERS), "11 12 - -")
	equal(group(game, "none", DPAD), "- - - -")
	game.edit(function() game.actions[wow.GAMEPAD_SLOT + LAYERS.both + LEFT - 1] = { "spell", 99 } end)
	equal(bar(game, BAR4, 2), "99 -")
end

function tests.editor_move_to_a_full_bar_is_undone()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { ltDpad = "BAR2" } }
	local item = { "item", 5 }
	put(game, BAR1, 11, 12)
	-- Skipped items take up slots, so the gamepad still has empty buttons.
	put(game, BAR2, 61, item, item, item, item, item, item, item, item, item, item, item)
	game.login()
	edit(game, { "RT", A, "LT", LEFT })
	equal(bar(game, BAR1, 3), "11 12 -")
	equal(bar(game, BAR2, 2), "61 item:5")
	equal(group(game, "RT", LETTERS), "11 12 - -")
	assert(printed(game, "is full"))
end

function tests.editor_keeps_a_bar_spell_also_listed_as_a_class_ability()
	local game = wow.new()
	GamepadAutoBarsDB = { fallbacks = { rtLetters = "CLASS" } }
	game.forms = { 5487 }
	put(game, BAR1, 5487, 11, 12)
	game.login()
	edit(game, { "RT", X, "RT", Y })
	equal(bar(game, BAR1, 3), "5487 12 11")
	edit(game, { "RT", A, "RT", X })
	equal(bar(game, BAR1, 3), "12 5487 11")
end

function tests.editor_undoes_a_move_that_a_mixed_destination_would_discard()
	local game = wow.new()
	GamepadAutoBarsDB = { fallbacks = { ltLetters = "CLASS" } }
	game.forms = { 5487 }
	put(game, BAR1, 5487)
	game.login()
	edit(game, { "RT", A, "LT", A })
	equal(bar(game, BAR1, 1), "5487")
	assert(printed(game, "that change was undone"))
end

function tests.editor_reorders_the_bar_behind_class_abilities()
	local game = wow.new()
	GamepadAutoBarsDB = { fallbacks = { bothLetters = "BAR3" } }
	game.hasTotems = true
	put(game, TOTEMS, 71, 72)
	put(game, BAR3, 71, 31, 32)
	game.login()
	equal(group(game, "both", LETTERS), "71 72 31 32")
	edit(game, { "both", Y, "both", B })
	equal(bar(game, BAR3, 4), "71 32 31 -")
	equal(group(game, "both", LETTERS), "71 72 32 31")
end

-- Lists the pictures that are not dimmed, by bar. Leaves out bars without any.
local function pictures(game)
	local rows = {}
	for _, region in ipairs(game.editorBars.regions) do
		if rawget(region, "text") then
			table.insert(rows, region.text .. ":")
		elseif region.alpha == 1 then
			rows[#rows] = rows[#rows] .. " " .. region.texture
		end
	end
	local bright = {}
	for _, row in ipairs(rows) do
		if row:sub(-1) ~= ":" then
			table.insert(bright, row)
		end
	end
	return table.concat(bright, ", ")
end

function tests.editor_changes_in_a_form_that_would_lose_an_action_are_undone()
	for _, item in ipairs({ false, { "item", 5 } }) do
		local game = wow.new()
		game.items = { [5] = { 1, "Restores 70 to 90 health.", 1 } }
		game.bags = { item and 5 }
		put(game, BAR1, 11)
		game.stanceBar = 7
		put(game, 73, 91, 92)
		game.login()
		local from, to = wow.STANCE_SLOT + A - 1, wow.GAMEPAD_SLOT + LEFT - 1
		equal(game.actions[to] and game.actions[to][2], item and 5 or nil)
		game.edit(function()
			game.actions[from], game.actions[to] = game.actions[to], game.actions[from]
			game.fire("ACTIONBAR_SLOT_CHANGED", to)
			equal(pictures(game):match("stance bar: (.*)"), "icon 91 icon 92")
		end)
		equal(bar(game, 73, 3), "91 92 -")
		equal(group(game, nil, LETTERS, wow.STANCE_SLOT), "91 92 - -")
		assert(printed(game, "that change was undone"))
	end
end

function tests.editor_moves_from_a_form_to_another_bar()
	local game = wow.new()
	put(game, BAR1, 11)
	put(game, BAR2, 61)
	game.stanceBar = 7
	put(game, 73, 91, 92)
	game.login()
	local from, to = wow.STANCE_SLOT + A - 1, wow.GAMEPAD_SLOT + LAYERS.LT + X - 1
	game.edit(function()
		game.actions[from], game.actions[to] = nil, game.actions[from]
		game.fire("ACTIONBAR_SLOT_CHANGED", to)
		equal(pictures(game), "Action Bar 1: icon 11, Action Bar 2: icon 61 icon 91, Form or stance bar: icon 92")
	end)
	equal(bar(game, 73, 2), "- 92")
	equal(bar(game, BAR2, 2), "61 91")
	equal(bar(game, BAR1, 2), "11 -")
end

function tests.editor_moves_an_action_within_a_fallback()
	local game = wow.new()
	GamepadAutoBarsDB = { fallbacks = { rtDpad = "BAR2" } }
	put(game, BAR1, 11, 12, 13, 14, 15)
	put(game, BAR2, 61, 62, 63, 64, 65, 66)
	game.login()
	equal(group(game, "RT", DPAD), "15 65 66 -")
	local right, down = wow.GAMEPAD_SLOT + LAYERS.RT + 2, wow.GAMEPAD_SLOT + LAYERS.RT + 3
	game.edit(function()
		game.actions[right], game.actions[down] = game.actions[down], game.actions[right]
	end)
	equal(bar(game, BAR2, 6), "61 62 63 64 66 65")
	equal(group(game, "RT", DPAD), "15 66 65 -")
end

function tests.editor_changes_on_buttons_with_forms_keep_the_fallback_bar()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { ltDpad = "CLASS", bothLetters = "NONE" }, fallbacks = { ltDpad = "BAR2" } }
	game.forms = { 5487 }
	put(game, BAR1, 11)
	put(game, BAR2, 61, 62, 63, 64, 65, 66)
	game.login()
	equal(group(game, "LT", DPAD), "5487 65 66 -")
	local up, right = wow.GAMEPAD_SLOT + LAYERS.LT + 1, wow.GAMEPAD_SLOT + LAYERS.LT + 2
	game.edit(function()
		game.actions[up], game.actions[right] = game.actions[right], game.actions[up]
	end)
	equal(bar(game, BAR2, 7), "61 62 63 64 65 66 -")
	equal(group(game, "LT", DPAD), "5487 65 66 -")
end

function tests.editor_swap_in_a_form_between_groups_of_one_bar_loses_nothing()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { rtLetters = "BAR2", rtDpad = "BAR2", ltLetters = "BAR2" } }
	put(game, BAR2, 1, 2, 3, 4, 5, 6, 7, 8, 9)
	game.stanceBar = 7
	game.login()
	local from, to = wow.STANCE_SLOT + A - 1, wow.GAMEPAD_SLOT + LAYERS.LT + A - 1
	game.edit(function()
		game.actions[from], game.actions[to] = game.actions[to], game.actions[from]
		game.fire("ACTIONBAR_SLOT_CHANGED", to)
		equal(pictures(game), "Action Bar 2: icon 1 icon 2 icon 3 icon 4 icon 5 icon 6 icon 7 icon 8 icon 9")
	end)
	equal(bar(game, BAR2, 10), "1 2 3 4 5 6 7 8 9 -")
	assert(printed(game, "that change was undone"))
end

function tests.editor_reports_a_change_that_it_cannot_keep_because_the_bar_changed_too()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	game.login()
	game.edit(function()
		game.actions[BAR1 + 2] = { "spell", 13 }
		game.actions[wow.GAMEPAD_SLOT + LAYERS.RT + A - 1] = nil
	end)
	equal(bar(game, BAR1, 3), "11 12 13")
	assert(printed(game, "that change was undone"))
end

function tests.closing_the_editor_while_it_holds_an_action_removes_nothing()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	game.login()
	game.edit(function()
		game.actions[wow.GAMEPAD_SLOT + LAYERS.RT + A - 1] = nil
		game.editor.displayedActionType = "SPELL"
	end)
	equal(bar(game, BAR1, 2), "11 12")
	equal(group(game, "RT", LETTERS), "11 12 - -")
	assert(printed(game, "undone"))
	game.editor.displayedActionType = "NONE"
	edit(game, { "RT", A })
	equal(bar(game, BAR1, 2), "- 12")
end

function tests.editor_pictures_follow_each_change()
	local game = wow.new()
	GamepadAutoBarsDB = { sources = { ltDpad = "BAR2" }, fallbacks = { bothLetters = "BAR3" } }
	game.hasTotems = true
	put(game, TOTEMS, 71)
	put(game, BAR1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10) -- Two more than the gamepad shows
	put(game, BAR2, 61)
	put(game, BAR3, 71, 31)
	game.login()
	local slot = wow.GAMEPAD_SLOT + LAYERS.RT + A - 1
	local shown
	local function See()
		game.fire("ACTIONBAR_SLOT_CHANGED", slot)
		shown = pictures(game)
	end
	game.edit(function()
		game.actions[slot] = nil
		See()
		equal(shown, "Action Bar 1: icon 2 icon 3 icon 4 icon 5 icon 6 icon 7 icon 8 icon 9, Action Bar 2: icon 61, "
			.. "Action Bar 3: icon 71 icon 31")
		game.actions[wow.GAMEPAD_SLOT + LAYERS.LT + LEFT - 1] = { "spell", 1 }
		See()
		equal(shown, "Action Bar 1: icon 2 icon 3 icon 4 icon 5 icon 6 icon 7 icon 8 icon 9, "
			.. "Action Bar 2: icon 61 icon 1, Action Bar 3: icon 71 icon 31")
	end)
	equal(bar(game, BAR1, 9), "- 2 3 4 5 6 7 8 9")
	game.edit(function() end)
	equal(pictures(game), shown)
end

function tests.editor_pictures_stay_when_a_change_will_be_undone()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	game.login()
	game.edit(function()
		local from, to = wow.GAMEPAD_SLOT + LAYERS.RT + A - 1, wow.GAMEPAD_SLOT + LAYERS.none + LEFT - 1
		game.actions[from], game.actions[to] = nil, game.actions[from]
		game.fire("ACTIONBAR_SLOT_CHANGED", to)
		equal(pictures(game), "Action Bar 1: icon 11 icon 12")
	end)
end

function tests.actions_move_between_the_gamepad_and_a_bar_that_it_does_not_show()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	put(game, BAR6, 146)
	game.login()
	game.edit(function()
		game.mayEditBars = true
		game.GamepadAutoBarsPicture6_1:OnClick()
		equal(game.cursor[2], 146)
		game.GamepadAutoBarsPicture1_1:OnClick()
		equal(game.cursor[2], 11)
		game.GamepadAutoBarsPicture8_12:OnClick()
		equal(game.cursor, nil)
		equal(group(game, "RT", LETTERS), "146 12 - -")
	end)
	equal(bar(game, BAR1, 2), "146 12")
	equal(bar(game, BAR6, 1), "-")
	assert(game.actions[180][2] == 11)
end

function tests.moving_a_picture_moves_the_action_on_its_bar()
	local game = wow.new()
	put(game, BAR1, 11, 12, 13)
	game.login()
	game.edit(function()
		game.mayEditBars = true
		-- A change in the editor that is not applied yet: A and X swap.
		local a, x = wow.GAMEPAD_SLOT + LAYERS.RT + A - 1, wow.GAMEPAD_SLOT + LAYERS.RT + X - 1
		game.actions[a], game.actions[x] = game.actions[x], game.actions[a]
		game.fire("ACTIONBAR_SLOT_CHANGED", a)
		equal(pictures(game), "Action Bar 1: icon 12 icon 11 icon 13")
		local first, second, third = game.GamepadAutoBarsPicture1_1, game.GamepadAutoBarsPicture1_2,
			game.GamepadAutoBarsPicture1_3
		first:OnDragStart()
		equal(game.cursor[2], 12)
		-- Placing on another action takes that one, which then goes to the first button.
		third:OnReceiveDrag()
		equal(game.cursor[2], 13)
		first:OnClick()
		equal(game.cursor, nil)
		equal(bar(game, BAR1, 3), "13 11 12")
		equal(group(game, "RT", LETTERS), "13 11 12 -")
		-- The picture is bright on its new button at once, without another change of an action bar.
		equal(pictures(game), "Action Bar 1: icon 13 icon 11 icon 12")
		-- Nothing moves while the editor holds an action, or in combat.
		game.editor.activeMode = "PLACE_OR_CLEAR_HELD_ACTION"
		second:OnDragStart()
		equal(game.cursor, nil)
		game.editor.activeMode, game.inCombat = nil, true
		second:OnDragStart()
		equal(game.cursor, nil)
		game.inCombat = false
	end)
	equal(bar(game, BAR1, 3), "13 11 12")
end

-- Clicks a picture. WoW then reports the changed bar.
local function click(game, picture)
	game["GamepadAutoBarsPicture" .. picture]:OnClick()
	game.fire("ACTIONBAR_SLOT_CHANGED", 1)
	game.runTimers()
end

-- Drops the held action on a gamepad button, as a click or a drag with the mouse does.
local function drop(game, slot)
	game.cursor, game.actions[slot] = game.actions[slot], game.cursor
	game.fire("ACTIONBAR_SLOT_CHANGED", slot)
	game.fire("CURSOR_CHANGED")
end

function tests.a_picture_dropped_on_a_gamepad_button_goes_back()
	-- Its own button, one of another bar, one without a bar and an empty one.
	for _, target in ipairs({ { "RT", A }, { "LT", A }, { "none", LEFT }, { "RT", LEFT } }) do
		local game = wow.new()
		put(game, BAR1, 11, 12)
		put(game, BAR2, 61, 62)
		game.items, game.bags = { [5] = { 1, "Restores 70 to 90 health.", 1 } }, { 5 }
		game.login()
		game.edit(function()
			game.mayEditBars = true
			click(game, "1_1")
			drop(game, wow.GAMEPAD_SLOT + LAYERS[target[1]] + target[2] - 1)
			game.runTimers()
			-- What was on the button is on the cursor. It is only a copy.
			if game.cursor then
				click(game, "8_1")
			end
			game.runTimers()
			equal(game.cursor, nil)
			equal(bar(game, BAR1, 2), "11 12")
			equal(group(game, "RT", LETTERS), "11 12 - -")
		end)
		equal(bar(game, BAR1, 2), "11 12")
		equal(bar(game, BAR2, 2), "61 62")
		equal(bar(game, 169, 1), "-")
		equal(group(game, "LT", LETTERS), "61 62 - -")
	end
end

function tests.a_picture_dropped_on_a_gamepad_button_goes_back_when_the_editor_closes()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	put(game, BAR2, 61)
	game.login()
	game.edit(function()
		game.mayEditBars = true
		click(game, "1_1")
		drop(game, wow.GAMEPAD_SLOT + LAYERS.LT + A - 1)
		game.cursor = nil
		-- Combat starts before the add-on has reacted.
		game.inCombat = true
		game.runTimers()
		game.inCombat = false
	end)
	equal(bar(game, BAR1, 2), "11 12")
	equal(bar(game, BAR2, 2), "61 -")
end

function tests.a_picture_dropped_outside_the_bars_is_removed()
	local game = wow.new()
	put(game, BAR1, 11, 12, 13)
	game.login()
	game.edit(function()
		game.mayEditBars = true
		click(game, "1_1")
		game.cursor = nil
		game.fire("CURSOR_CHANGED")
		game.runTimers()
		equal(bar(game, BAR1, 3), "- 12 13")
		equal(group(game, "RT", LETTERS), "12 13 - -")
		-- After a swap, the action that was displaced can be removed too.
		click(game, "1_2")
		click(game, "1_3")
		equal(game.cursor[2], 13)
		game.cursor = nil
		game.fire("CURSOR_CHANGED")
		game.runTimers()
	end)
	equal(bar(game, BAR1, 3), "- - 12")
	equal(group(game, "RT", LETTERS), "12 - - -")
end

function tests.a_displaced_picture_dropped_on_its_gamepad_button_goes_back()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	game.login()
	game.edit(function()
		game.mayEditBars = true
		click(game, "1_1")
		click(game, "1_2")
		equal(game.cursor[2], 12)
		local slot = wow.GAMEPAD_SLOT + LAYERS.RT + X - 1
		if game.actions[slot] and game.actions[slot][2] == 12 then
			game.cursor = nil -- WoW takes an equal action off the cursor
		else
			drop(game, slot)
			game.cursor = nil
		end
		game.fire("CURSOR_CHANGED")
		game.runTimers()
	end)
	equal(bar(game, BAR1, 2), "12 11")
end

function tests.a_held_picture_waits_for_combat_to_end()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	game.login()
	game.edit(function()
		game.mayEditBars = true
		click(game, "1_1")
		game.inCombat = true
		click(game, "1_2")
		game.runTimers()
		equal(game.cursor[2], 11)
		game.inCombat = false
		game.fire("PLAYER_REGEN_ENABLED")
		game.runTimers()
		click(game, "1_2")
		click(game, "1_1")
		equal(game.cursor, nil)
	end)
	equal(bar(game, BAR1, 2), "12 11")
	equal(group(game, "RT", LETTERS), "12 11 - -")
end

function tests.changes_without_the_editor_never_reach_the_normal_bars()
	local game = wow.new()
	put(game, BAR1, 11, 12)
	local ns = game.login()
	game.actions[wow.GAMEPAD_SLOT + LAYERS.RT + A - 1] = nil
	ns.ScheduleUpdate()
	game.runTimers()
	equal(group(game, "RT", LETTERS), "11 12 - -")
end

-- id = { subclass, spell description, minimum level, item level }
local ITEMS = {
	[118] = { 1, "Restores 70 to 90 health.", 1, 5 },
	[929] = { 1, "Restores 280 to 360 health.", 12, 22 },
	[3928] = { 1, "Restores 1,050 to 1,750 health.", 45, 55 },
	[4596] = { 1, "Restores 999 health.", 5, 15 }, -- A misleading amount
	[3385] = { 1, "Restores 280 to 360 mana.", 14, 24 },
	[2455] = { 1, "Restores 140 to 180 mana.", 5, 15 },
	[2456] = { 1, "Restores 90 to 150 mana and 90 to 150 health.", 5, 15 },
	[20520] = { 0, "Restores 900 to 1500 mana at the cost of 600 to 1000 life.", 1, 55 },
	[1251] = { 7, "Heals 66 damage over 6 sec.", 0, 5 },
	[2581] = { 7, "Heals 114 damage over 6 sec.", 0, 10 },
	[5512] = { 0, "Instantly restores 100 life.", 1, 10 },
	[4540] = { 5, "Restores 61 health over 18 sec. Must remain seated while eating.", 1, 5 },
	[4541] = { 5, "Restores 61 health over 18 sec. Must remain seated while eating.", 1, 5 },
	[159] = { 5, "Restores 151 mana over 18 sec. Must remain seated while drinking.", 1, 5 },
	[9] = { 2, "Increases maximum health by 50 for 60 min.", 1, 5 },
	[3012] = { 4, "Increases the target's Agility by 5 for 30 min.", 10, 20 },
	[7] = { 8, "Throws a snowball.", 1, 1 },
	[8] = { 4, "Increases Stamina by 4 for 30 min.", 1, 15 },
	[2459] = { 1, "Increases run speed by 50% for 15 sec.", 5, 15 },
	[5634] = { 1, "Makes you immune to stun effects for the next 30 sec.", 10, 30 },
	[7676] = { 0, "Instantly restores 100 energy.", 5, 15 },
	[5631] = { 1, "Increases Rage by 20 to 40.", 4, 14 },
	[5] = { 0, "Improves your average luck.", 1, 1 },
}

local function consumables(level, bags, choices, class)
	local game = wow.new()
	game.items, game.bags, game.level, game.class = ITEMS, bags, level, class or "SHAMAN"
	put(game, BAR1, 11)
	game.login()
	for option, label in pairs(choices or {}) do
		game.choose(option, label)
	end
	return (group(game, "none", DPAD):gsub("item:", ""))
end

-- Results list D-pad up, right, down and left.
function tests.dpad_puts_potions_at_the_sides_and_combat_items_on_top_and_below()
	equal(consumables(14, { 118, 929, 2455, 1251, 5512, 4540, 159, 9 }), "5512 2455 1251 929")
	-- Healing stays on the left and mana on the right when the other runs out.
	equal(consumables(14, { 929, 1251, 5512 }), "5512 - 1251 929")
	equal(consumables(14, { 2455, 1251, 5512 }), "5512 2455 1251 -")
end

function tests.dpad_gives_each_button_the_best_item_of_its_kind()
	local bags = { 118, 929, 2455, 1251, 4540, 159, 3012, 8 }
	local function Choose(top, right, bottom, left)
		return consumables(14, bags, {
			["Consumables: Top"] = top, ["Consumables: Right"] = right, ["Consumables: Bottom"] = bottom,
			["Consumables: Left"] = left,
		})
	end
	local potions, food, buffs = "Health and mana potions", "Food and drink", "Other"
	-- One button prefers mana to health and drink to food.
	equal(Choose(potions, food, buffs, "None"), "2455 159 3012 -")
	equal(Choose(food, food, food, food), "4540 2455 159 929")
	equal(Choose(potions, potions, potions, potions), "1251 2455 159 929")
	equal(Choose(buffs, buffs, buffs, buffs), "3012 8 2455 929")
end

function tests.dpad_leaves_a_button_set_to_none_empty()
	local bags = { 118, 929, 2455, 1251, 2581, 4540 }
	equal(consumables(14, bags, { ["Consumables: Top"] = "None" }), "- 2455 2581 929")
	local none = {}
	for _, place in ipairs({ "Top", "Right", "Bottom", "Left" }) do
		none["Consumables: " .. place] = "None"
	end
	equal(consumables(14, bags, none), "- - - -")
end

function tests.dpad_fills_the_buttons_of_a_missing_kind_by_priority()
	equal(consumables(14, { 929, 2455, 4540, 159 }), "4540 2455 159 929")
	equal(consumables(14, { 5512, 1251, 159, 3012 }), "5512 159 1251 3012")
	equal(consumables(14, { 929, 7676, 5512, 1251 }, nil, "ROGUE"), "5512 1251 7676 929")
	local bags = { 929, 2455, 4540, 159, 3012 }
	equal(consumables(14, bags, { ["Consumables: 1st choice"] = "Other" }), "3012 2455 159 929")
	local none = {}
	for _, choice in ipairs({ "1st", "2nd", "3rd", "4th" }) do
		none["Consumables: " .. choice .. " choice"] = "None"
	end
	equal(consumables(14, bags, none), "- 2455 - 929")
end

function tests.dpad_shows_one_item_of_each_type_but_several_other_items()
	equal(consumables(14, { 118, 929, 4596 }), "- - - 929")
	equal(consumables(14, { 2455, 3385 }), "- 3385 - -")
	equal(consumables(14, { 1251, 2581 }), "2581 - - -")
	equal(consumables(14, { 4540, 4541 }), "4541 - - -")
	equal(consumables(14, { 3012, 8, 2459, 5634 }), "3012 5634 8 2459")
	-- A potion that restores both leaves room for a healing potion.
	equal(consumables(14, { 2456, 118 }), "- 2456 - 118")
end

function tests.dpad_replaces_a_used_up_item_on_the_same_button()
	local game = wow.new()
	game.items, game.level, game.bags = ITEMS, 14, { 3385, 2455, 929, 118, 2581, 1251, 5512 }
	put(game, BAR1, 11)
	game.login()
	local function UseUp(id)
		for index, other in ipairs(game.bags) do
			if other == id then
				table.remove(game.bags, index)
			end
		end
		game.fire("BAG_UPDATE_DELAYED")
		game.runTimers()
		return (group(game, "none", DPAD):gsub("item:", ""))
	end
	equal((group(game, "none", DPAD):gsub("item:", "")), "5512 3385 2581 929")
	equal(UseUp(3385), "5512 2455 2581 929")
	equal(UseUp(929), "5512 2455 2581 118")
	equal(UseUp(2581), "5512 2455 1251 118")
	-- WoW allows no changes in combat, so the next best item comes when it ends.
	table.insert(game.bags, 3385)
	equal(UseUp(0), "5512 3385 1251 118")
	game.inCombat = true
	equal(UseUp(3385), "5512 3385 1251 118")
	game.inCombat = false
	game.fire("PLAYER_REGEN_ENABLED")
	game.runTimers()
	equal((group(game, "none", DPAD):gsub("item:", "")), "5512 2455 1251 118")
end

function tests.dpad_ranks_restricted_items_last_in_their_kind()
	local function Fill(bags, choices)
		return consumables(60, bags, choices)
	end
	ITEMS[999010] = { 1, "Restores 21 mana and 32 health. This item cannot be used outside of Skywall.", 1, 70 }
	ITEMS[17348] = { 1, "???", 45, 55 }
	ITEMS[20243] = { 7, "Heals 2000 damage over 8 sec. Usable only inside Arathi Basin.", 45, 55 }
	-- Restricted potions are other items, so they do not take the place of the usual ones.
	equal(Fill({ 999010, 118, 929, 2455, 3012 }), "3012 2455 999010 929")
	local other = { ["Consumables: Top"] = "Other", ["Consumables: Bottom"] = "Other" }
	equal(Fill({ 999010, 929, 2455, 3012 }, other), "3012 2455 999010 929")
	equal(Fill({ 17348, 929, 2455, 3012, 2459 }, other), "3012 2455 2459 929")
	-- A restricted bandage only shows without another one.
	equal(Fill({ 20243, 929, 2455, 1251 }), "1251 2455 - 929")
	equal(Fill({ 20243, 929, 2455 }), "20243 2455 - 929")
	equal(Fill({ 999010, 929 }), "999010 - - 929")
	equal(Fill({ 999010, 929 }, { ["Consumables: 4th choice"] = "None" }), "- - - 929")
	ITEMS[999010], ITEMS[17348], ITEMS[20243] = nil, nil, nil
	for _, restriction in ipairs({ "Only works outdoors.", "Can only be used on undead.", "Cannot be used while swimming.",
		"Can't be used in raids.", "Not usable in dungeons." }) do
		ITEMS[999011] = { 1, "Restores 900 health. " .. restriction, 1, 70 }
		equal(Fill({ 999011, 118 }), "999011 - - 118")
	end
	ITEMS[999011] = nil
end

function tests.dpad_skips_items_above_the_level()
	equal(consumables(5, { 118, 929 }), "- - - 118")
	equal(consumables(14, {}), "- - - -")
end

function tests.dpad_ranks_by_item_level_then_by_id_in_any_bag_order()
	equal(consumables(14, { 929, 4596, 118 }), "- - - 929")
	equal(consumables(14, { 118, 4596, 929 }), "- - - 929")
	local food = { ["Consumables: Top"] = "Food and drink" }
	equal(consumables(14, { 4540, 4541 }, food):match("%S+"), "4541")
	equal(consumables(14, { 4541, 4540 }, food):match("%S+"), "4541")
end

function tests.dpad_fills_what_is_left_with_scrolls_and_elixirs_only()
	equal(consumables(14, { 7, 3012, 929 }), "3012 - - 929")
end

function tests.dpad_shows_one_of_each_combat_item_in_order()
	-- Healthstone, energy or rage, then bandage. Items with a short effect are other items.
	equal(consumables(14, { 2459, 5634, 7676, 1251, 5512 }, nil, "ROGUE"), "5512 1251 7676 5634")
	equal(consumables(14, { 2459, 7676, 1251, 5512, 929 }, nil, "ROGUE"), "5512 1251 7676 929")
	equal(consumables(14, { 2459, 929, 2455, 1251, 4540 }), "1251 2455 4540 929")
	equal(consumables(14, { 2459, 5634, 5 }), "5634 2459 - -")
end

function tests.dpad_shows_only_what_helps_the_class()
	local bags = { 2455, 159, 7676, 5631 }
	equal(consumables(14, bags), "- 2455 159 -")
	equal(consumables(14, bags, nil, "WARRIOR"), "5631 - - -")
	equal(consumables(14, bags, nil, "ROGUE"), "7676 - - -")
	equal(consumables(14, bags, nil, "DRUID"), "7676 2455 159 -")
	equal(consumables(14, { 2456 }, nil, "WARRIOR"), "- - - 2456")
end

function tests.dpad_does_not_take_a_rune_that_costs_health_for_a_healthstone()
	equal(consumables(14, { 20520, 5512 }), "5512 20520 - -")
end

function tests.dpad_knows_core_items_without_reading_them()
	-- Subclass, item level and the result for one item alone
	local core = {
		[13446] = { 1, 55, "- - - 13446" },
		[13444] = { 1, 59, "- 13444 - -" },
		[18253] = { 1, 60, "- 18253 - -" },
		[9421] = { 0, 58, "9421 - - -" },
		[14530] = { 7, 58, "14530 - - -" },
	}
	for _, description in ipairs({ "???", "" }) do
		for id, item in pairs(core) do
			local game = wow.new()
			game.locale, game.level, game.bags = "ruRU", 60, { id }
			game.items = { [id] = { item[1], description, 1, item[2] } }
			put(game, BAR1, 11)
			game.login()
			equal((group(game, "none", DPAD):gsub("item:", "")), item[3])
		end
	end
end

function tests.dpad_goes_by_the_words_of_an_unknown_potion()
	local game = wow.new()
	game.level, game.bags = 60, { 118, 999001 }
	game.items = { [118] = ITEMS[118], [999001] = { 1, "Restores 5 health.", 1, 70 } }
	put(game, BAR1, 11)
	game.login()
	equal(group(game, "none", DPAD), "- - - item:999001")
end

function tests.dpad_works_without_english()
	local game = wow.new()
	game.locale, game.level = "deDE", 60
	game.items = {
		[999001] = { 1, "Stellt 70 bis 90 Punkt(e) Gesundheit wieder her.", 1, 5 },
		[999002] = { 1, "Stellt 140 bis 180 Punkt(e) Mana wieder her.", 5, 15 },
		[12190] = { 1, "Ihr schlaft 12 Sek. lang und erhaltet 1200 Gesundheit und 1200 Mana.", 35, 45 },
		[4540] = { 5, "Stellt im Verlauf von 18 Sek. 61.2 Punkt(e) Gesundheit wieder her.", 1, 5 },
		[159] = { 5, "Stellt im Verlauf von 18 Sek. 151.2 Punkt(e) Mana wieder her.", 1, 5 },
		[5512] = { 0, "Stellt sofort 100 Leben wieder her.", 1, 10 },
		[1251] = { 7, "Heilt 66 Schaden.", 0, 5 },
		[3012] = { 4, "Beweglichkeit des Ziels um 5 erh\195\182ht.", 10, 20 },
		[7] = { 8, "Wirft einen Schneeball.", 1, 1 },
	}
	local function Fill(...)
		game.bags = { ... }
		game.fire("BAG_UPDATE_DELAYED")
		game.runTimers()
		return (group(game, "none", DPAD):gsub("item:", ""))
	end
	HEALTH = "Gesundheit"
	put(game, BAR1, 11)
	game.login()
	equal(Fill(999001, 999002, 4540, 159), "4540 999002 159 999001")
	equal(Fill(999001, 999002, 5512, 12190), "5512 999002 12190 999001")
	equal(Fill(1251, 3012, 7), "1251 3012 - -")
end

function tests.dpad_waits_for_the_description_of_a_new_item()
	local game = wow.new()
	game.items, game.unloadedSpells = ITEMS, { [4540] = true }
	put(game, BAR1, 11)
	game.login()
	game.bags = { 4540 }
	game.fire("BAG_UPDATE_DELAYED")
	equal(group(game, "none", DPAD), "- - - -")
	game.runTimers()
	equal(group(game, "none", DPAD), "item:4540 - - -")
end

function tests.dpad_gets_nothing_more_from_a_repeated_priority()
	local bags = { 118, 929, 2455, 2456, 4540, 4541, 159, 3012, 9 }
	local function Choose(...)
		local first, second, third, fourth = ...
		return consumables(14, bags, {
			["Consumables: 1st choice"] = first, ["Consumables: 2nd choice"] = second,
			["Consumables: 3rd choice"] = third, ["Consumables: 4th choice"] = fourth,
		})
	end
	for _, label in ipairs({ "Health and mana potions", "Other", "Food and drink" }) do
		local expected = Choose(label, "None", "None", "None")
		equal(Choose(label, label, "None", "None"), expected)
		equal(Choose("None", label, "None", "None"), expected)
	end
end

function tests.dpad_ignores_a_saved_kind_that_no_longer_exists()
	local game = wow.new()
	GamepadAutoBarsDB = { consumableOrder = { "POTIONS", "BANDAGES", "FOOD", "BUFFS", "OTHER" } }
	game.items, game.bags, game.level = ITEMS, { 929 }, 14
	put(game, BAR1, 11)
	game.login()
	equal(group(game, "none", DPAD), "- - - item:929")
end

function tests.dpad_keeps_an_order_saved_before_combat_items()
	local game = wow.new()
	GamepadAutoBarsDB = { consumableOrder = { "BUFFS", "BANDAGES", "NONE", "POTIONS" } }
	game.items, game.bags = ITEMS, { 929, 1251, 5512, 4540, 3012 }
	game.level = 14
	put(game, BAR1, 11)
	game.login()
	equal(group(game, "none", DPAD), "item:5512 item:3012 item:1251 item:929")
end

return tests
