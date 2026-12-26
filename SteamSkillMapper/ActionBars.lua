-- Fills the gamepad bars from the sources that the options name. The normal bars never change.
local _, ns = ...

-- Positions on a gamepad bar: 1 to 4 are D-pad left, up, right, down, and 5 to 8 are X, Y, B, A.
local LETTERS = { 8, 5, 6, 7 } -- A, X, Y, B
local DPAD = { 2, 3, 4, 1 } -- up, right, down, left
local BUTTONS_PER_BAR = 12
-- First action slot of each normal bar. Bars that WoW does not show work too.
local BARS = { BAR1 = 1, BAR2 = 61, BAR3 = 49, BAR4 = 25, BAR5 = 37, BAR6 = 145, BAR7 = 157, BAR8 = 169 }

-- Groups with the same source share it in this order: the first takes four abilities, the next the following four.
ns.GROUPS = {
	{ id = "dpad", name = "D-pad", first = 0, positions = DPAD, default = "CONSUMABLES" },
	{ id = "rtLetters", name = "RT + A, X, Y, B", first = 16, positions = LETTERS, default = "BAR1", isStanceBar = true },
	{ id = "rtDpad", name = "RT + D-pad", first = 16, positions = DPAD, default = "BAR1", isStanceBar = true },
	{ id = "ltLetters", name = "LT + A, X, Y, B", first = 8, positions = LETTERS, default = "BAR2" },
	{ id = "ltDpad", name = "LT + D-pad", first = 8, positions = DPAD, default = "BAR2" },
	{ id = "bothLetters", name = "LT + RT + A, X, Y, B", first = 24, positions = LETTERS, default = "CLASS" },
	{ id = "bothDpad", name = "LT + RT + D-pad", first = 24, positions = DPAD, default = "BAR4" },
}
ns.SOURCES = {
	{ "BAR1", "Action Bar 1" },
	{ "BAR2", "Action Bar 2" },
	{ "BAR3", "Action Bar 3" },
	{ "BAR4", "Action Bar 4" },
	{ "BAR5", "Action Bar 5" },
	{ "BAR6", "Action Bar 6" },
	{ "BAR7", "Action Bar 7" },
	{ "BAR8", "Action Bar 8" },
	{ "CLASS", "Class, then Bar 3" },
	{ "TRADE", "Trade skills" },
	{ "CONSUMABLES", "Consumables" },
	{ "MANUAL", "Leave as it is" },
}
local STANCE_CVAR = "GamepadStanceBarOverride"

local frame = CreateFrame("Frame")
local scheduled, waiting
local reported, requested = {}, {}

local function Say(text)
	print("Steam Skill Mapper: " .. text)
end

local function Read(slot)
	local kind, id, subtype = GetActionInfo(slot)
	if not kind then
		return {}
	end
	-- A macro's id can be the spell it would cast now, so its name identifies it.
	return { kind = kind, id = id, subtype = subtype, macro = kind == "macro" and GetActionText(slot) or nil }
end

local function IsSame(a, b)
	if a.kind ~= b.kind then
		return false
	end
	if a.macro then
		return a.macro == b.macro
	end
	return a.id == b.id and (a.subtype == b.subtype or not a.subtype or not b.subtype)
end

local function PickupFlyout(id)
	local bank = Enum.SpellBookSpellBank.Player
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		for index = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
			local kind, actionID = C_SpellBook.GetSpellBookItemType(index, bank)
			if kind == Enum.SpellBookItemType.Flyout and actionID == id then
				C_SpellBook.PickupSpellBookItem(index, bank)
				return
			end
		end
	end
end

local PICKUP = {
	spell = function(action) C_Spell.PickupSpell(action.id) end,
	item = function(action) C_Item.PickupItem(action.id) end,
	macro = function(action) PickupMacro(action.macro and GetMacroIndexByName(action.macro) or action.id) end,
	flyout = function(action) PickupFlyout(action.id) end,
}

-- Returns false for an action that could not be copied, and leaves its slot empty.
local function Write(slot, action)
	if IsSame(Read(slot), action) then
		return true
	end
	ClearCursor()
	local copied = true
	if action.kind then
		if PICKUP[action.kind] then
			PICKUP[action.kind](action)
		end
		copied = GetCursorInfo() ~= nil
		-- An item that is not in the bags may need its data from the server first.
		if not copied and action.kind == "item" and not requested[action.id] then
			requested[action.id] = true
			C_Item.RequestLoadItemDataByID(action.id)
			C_Timer.After(2, ns.ScheduleSync)
			return true
		end
	end
	if action.kind and copied then
		PlaceAction(slot)
	elseif GetActionInfo(slot) then
		PickupAction(slot)
	end
	ClearCursor()
	return copied
end

local function WriteWithBackup(slot, action)
	local backup = SteamSkillMapperCharDB.backup
	if not backup[slot] then
		backup[slot] = Read(slot)
	end
	return Write(slot, action)
end

local function GetGamepadSlot(position)
	return GamepadActionBarBindingUtil.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(1, position)
end

-- Skips empty buttons: a button's place on the keyboard means nothing on a gamepad.
local function ReadBar(first, tradeNames)
	local db, actions = SteamSkillMapperCharDB, {}
	for slot = first, first + BUTTONS_PER_BAR - 1 do
		local action = Read(slot)
		local isTrade = action.kind == "spell" and tradeNames[C_Spell.GetSpellName(action.id)]
		if action.kind and not (db.skipTrade and isTrade) and not (db.skipItems and action.kind == "item") then
			table.insert(actions, action)
		end
	end
	return actions
end

-- Returns a function that takes the next action from a source. It returns nil while the source is still loading.
local function CreateReader(firstOfBar1)
	local tradeSkills, tradeNames = ns.GetTradeSkills()
	local lists, taken = {}, {}
	local function Take(source)
		if not lists[source] then
			if source == "CLASS" then
				lists.CLASS = ns.GetClassAbilities()
			elseif source == "TRADE" then
				lists.TRADE = tradeSkills
			elseif source == "CONSUMABLES" then
				lists.CONSUMABLES = ns.GetConsumables()
			else
				lists[source] = ReadBar(source == "BAR1" and firstOfBar1 or BARS[source], tradeNames)
			end
			if not lists[source] then
				return nil
			end
		end
		taken[source] = (taken[source] or 0) + 1
		local action = lists[source][taken[source]]
		if action or source ~= "CLASS" then
			return action or {}
		end
		local function IsClassAbility(candidate)
			for _, ability in pairs(lists.CLASS) do
				if IsSame(ability, candidate) then
					return true
				end
			end
			return false
		end
		repeat
			action = Take("BAR3")
		until not action.kind or not IsClassAbility(action)
		return action
	end
	return Take
end

local function FillGroup(group, take, getSlot)
	local source = SteamSkillMapperCharDB.sources[group.id]
	if source == "MANUAL" then
		return
	end
	for _, position in ipairs(group.positions) do
		local action = take(source)
		if not action then
			return
		end
		local key = action.kind and action.kind .. tostring(action.macro or action.id)
		if not WriteWithBackup(getSlot(position), action) and not reported[key] then
			reported[key] = true
			Say(("one action for %s cannot be copied to the gamepad."):format(group.name))
		end
	end
end

local function HasActions()
	for _, first in pairs(BARS) do
		for slot = first, first + BUTTONS_PER_BAR - 1 do
			if GetActionInfo(slot) then
				return true
			end
		end
	end
	return false
end

-- Action bars cannot change in combat, and a held action must not be dropped.
local function IsBlocked()
	return InCombatLockdown() or GetCursorInfo() ~= nil
end

local function Sync()
	scheduled = nil
	if not SteamSkillMapperCharDB.sync then
		return
	end
	waiting = IsBlocked()
	-- Empty bars everywhere mean that WoW has not loaded them yet.
	if waiting or not HasActions() then
		return
	end
	local take = CreateReader(BARS.BAR1)
	for _, group in ipairs(ns.GROUPS) do
		FillGroup(group, take, function(position) return GetGamepadSlot(group.first + position) end)
	end
	-- In a form or stance, its own bar takes the place of the RT bar, as it does for Action Bar 1.
	if not SteamSkillMapperCharDB.stanceBar then
		SteamSkillMapperCharDB.stanceBar = C_CVar.GetCVar(STANCE_CVAR)
		C_CVar.SetCVar(STANCE_CVAR, tostring(Enum.GamepadStanceBarOverride.Page1RightBar))
	end
	local stance = C_ActionBar.HasBonusActionBar()
		and C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance()
	if stance then
		take = CreateReader((C_ActionBar.GetBonusBarIndex() - 1) * BUTTONS_PER_BAR + 1)
		for _, group in ipairs(ns.GROUPS) do
			if group.isStanceBar then
				FillGroup(group, take, function(position) return stance + position - 1 end)
			end
		end
	end
end

function ns.ScheduleSync()
	if not scheduled then
		scheduled = true
		C_Timer.After(0.5, Sync)
	end
end

-- Puts back what the gamepad bars held before the first copy. The caller turns copying off.
function ns.RestoreGamepadBars()
	local db = SteamSkillMapperCharDB
	if IsBlocked() then
		Say("finish combat and put down what the pointer holds, then restore again.")
		return false
	end
	local failed = 0
	for slot, action in pairs(db.backup) do
		if Write(slot, action) and IsSame(Read(slot), action) then
			db.backup[slot] = nil
		else
			failed = failed + 1
		end
	end
	if db.stanceBar then
		C_CVar.SetCVar(STANCE_CVAR, db.stanceBar)
	end
	db.stanceBar = nil
	Say(failed == 0 and "gamepad bars restored."
		or ("gamepad bars restored, except %d. Press Restore again to retry."):format(failed))
	return true
end

-- The gamepad's own slots come after those of every normal, form and totem bar.
local function IsSource(slot)
	return slot < GetGamepadSlot(1)
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, slot)
	if event == "PLAYER_LOGIN" then
		SteamSkillMapperCharDB = SteamSkillMapperCharDB or { sync = true, backup = {} }
		local db = SteamSkillMapperCharDB
		db.sources = db.sources or {}
		for _, group in ipairs(ns.GROUPS) do
			db.sources[group.id] = db.sources[group.id] or group.default
		end
		db.consumableOrder = db.consumableOrder or { unpack(ns.DEFAULT_CONSUMABLE_ORDER) }
		if db.skipTrade == nil then
			db.skipTrade, db.skipItems = true, false
		end
		for _, name in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "UPDATE_BONUS_ACTIONBAR",
			"PLAYER_REGEN_ENABLED", "CURSOR_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP",
			"SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORMS", "UPDATE_MULTI_CAST_ACTIONBAR" }) do
			frame:RegisterEvent(name)
		end
	elseif event == "PLAYER_REGEN_ENABLED" or event == "CURSOR_CHANGED" then
		if waiting then
			ns.ScheduleSync()
		end
	elseif event ~= "ACTIONBAR_SLOT_CHANGED" or IsSource(slot) then
		ns.ScheduleSync()
	end
end)
