-- Fills the gamepad bars from the sources that the options name.
local _, ns = ...

-- Positions on a gamepad bar: 1 to 4 are D-pad left, up, right, down, and 5 to 8 are X, Y, B, A.
local LETTERS = { 8, 5, 6, 7 } -- A, X, Y, B
local DPAD = { 2, 3, 4, 1 } -- up, right, down, left
-- Commands keep their places, which are numbered top, right, bottom, left.
local HAS_PLACES = { COMMANDS = true, PET = true }
local PLACES = { 4, 1, 2, 3, 4, 1, 2, 3 } -- By position
ns.BUTTONS_PER_BAR = 12
-- First action slot of each normal bar. Bars that WoW does not show work too.
local BARS = { BAR1 = 1, BAR2 = 61, BAR3 = 49, BAR4 = 25, BAR5 = 37, BAR6 = 145, BAR7 = 157, BAR8 = 169 }

-- Groups with the same source share it in this order: the first takes four abilities, the next the following four.
ns.GROUPS = {
	{ id = "dpad", name = "D-pad", first = 0, positions = DPAD, default = "CONSUMABLES" },
	{ id = "rtLetters", name = "RT + A, X, Y, B", first = 16, positions = LETTERS, default = "BAR1", isStanceBar = true },
	{ id = "rtDpad", name = "RT + D-pad", first = 16, positions = DPAD, default = "BAR1", isStanceBar = true },
	{ id = "ltLetters", name = "LT + A, X, Y, B", first = 8, positions = LETTERS, default = "BAR2" },
	{ id = "ltDpad", name = "LT + D-pad", first = 8, positions = DPAD, default = "COMMANDS" },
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
	{ "COMMANDS", "Commands" },
	{ "PET", "Pet commands" },
	{ "NONE", "None" },
	{ "MANUAL", "Leave as it is" },
}
ns.CHECKBOX_DEFAULTS = { autoBars = true, skipTrade = true, skipItems = true, steam = false }
local STANCE_CVAR = "GamepadStanceBarOverride"

local frame = CreateFrame("Frame")
local scheduled, waiting
local lastFills, hasEdits -- What each fill wrote, and whether WoW's gamepad bar editor was open since
local isMoving -- Whether an action is being moved between the pictures of the action bars
local held -- The action that was last taken from a picture, and the slot that it left
local reported, requested = {}, {}

-- Every chat message goes through this, so that all name the addon.
function ns.Say(text)
	print("Gamepad Auto Bars: " .. text)
end

function ns.Read(slot)
	local kind, id, subtype = GetActionInfo(slot)
	if not kind then
		return {}
	end
	-- A macro's id can be the spell it would cast now, so its name identifies it.
	return { kind = kind, id = id, subtype = subtype, macro = kind == "macro" and GetActionText(slot) or nil }
end

function ns.IsSame(a, b)
	if a.kind ~= b.kind then
		return false
	end
	if a.macro then
		return a.macro == b.macro
	end
	return a.id == b.id and (a.subtype == b.subtype or not a.subtype or not b.subtype)
end

-- Returns the position of an action in a list.
function ns.Find(actions, action)
	for index, candidate in ipairs(actions) do
		if ns.IsSame(candidate, action) then
			return index
		end
	end
end

local Read, IsSame = ns.Read, ns.IsSame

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
			C_Timer.After(2, ns.ScheduleUpdate)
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

-- Notes the group too, because a group that is left as it is keeps what it holds.
local function WriteWithBackup(slot, action, group)
	local backup = GamepadAutoBarsCharDB.backup
	if not backup[slot] then
		backup[slot] = Read(slot)
		backup[slot].group = group.id
	end
	return Write(slot, action)
end

local function GetGamepadSlot(position)
	return GamepadActionBarBindingUtil.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(1, position)
end

-- Skips empty buttons: a button's place on the keyboard means nothing on a gamepad.
local function ReadBar(first, tradeNames)
	local db, actions, before = GamepadAutoBarsDB, {}, {}
	for slot = first, first + ns.BUTTONS_PER_BAR - 1 do
		local action = Read(slot)
		before[slot] = action
		local isTrade = action.kind == "spell" and tradeNames[C_Spell.GetSpellName(action.id)]
		if action.kind and not (db.skipTrade and isTrade) and not (db.skipItems and action.kind == "item") then
			action.slot = slot
			table.insert(actions, action)
		end
	end
	return actions, before
end

-- Returns a function that takes the next action from a source, which returns nil while the source is still loading, and
-- a record of the fill for ns.ApplyEdits.
local function CreateReader(firstOfBar1)
	local tradeSkills, tradeNames = ns.GetTradeSkills()
	local lists, taken = {}, {}
	local fill = { cells = {}, bars = {}, classAbilities = {} }
	local function Load(source)
		if source == "CLASS" then
			local abilities = ns.GetClassAbilities()
			for _, ability in pairs(abilities) do
				table.insert(fill.classAbilities, ability)
			end
			return abilities
		elseif source == "TRADE" then
			return tradeSkills
		elseif source == "CONSUMABLES" then
			return ns.GetConsumables()
		elseif source == "COMMANDS" then
			return ns.GetCommands()
		elseif source == "PET" then
			return ns.GetPetCommands()
		elseif source == "NONE" then
			return {}
		end
		local first = source == "BAR1" and firstOfBar1 or BARS[source]
		local actions, before = ReadBar(first, tradeNames)
		fill.bars[source] = {
			name = first == BARS[source] and "Action Bar " .. source:sub(4) or "Form or stance bar",
			first = first, actions = actions, before = before,
		}
		return actions
	end
	local function Take(source, position)
		lists[source] = lists[source] or Load(source)
		if not lists[source] then
			return nil
		end
		if HAS_PLACES[source] then
			return lists[source][PLACES[position]] or {}
		end
		taken[source] = (taken[source] or 0) + 1
		local action = lists[source][taken[source]]
		if action then
			action.shown = true
		end
		if action or source ~= "CLASS" then
			return action or {}
		end
		repeat
			action = Take("BAR3")
			action.hidden = action.kind and ns.Find(fill.classAbilities, action) ~= nil
		until not action.hidden
		return action
	end
	return Take, fill
end

-- Returns false while the source is still loading.
local function FillGroup(group, take, fill, getSlot)
	local source = GamepadAutoBarsDB.sources[group.id]
	if source == "MANUAL" then
		return true
	end
	for _, position in ipairs(group.positions) do
		local action = take(source, position)
		if not action then
			return false
		end
		local slot = getSlot(position)
		local key = action.kind and action.kind .. tostring(action.macro or action.id)
		if not WriteWithBackup(slot, action, group) and not reported[key] then
			reported[key] = true
			ns.Say(("WoW does not allow one of the actions for %s on the gamepad. Its button stays empty."):format(group.name))
		end
		table.insert(fill.cells, { slot = slot, source = source, action = action, actual = Read(slot) })
	end
	return true
end

local function HasActions()
	for _, first in pairs(BARS) do
		for slot = first, first + ns.BUTTONS_PER_BAR - 1 do
			if GetActionInfo(slot) then
				return true
			end
		end
	end
	return false
end

-- Action bars cannot change in combat, and a held action must not be dropped. WoW's gamepad bar editor holds an action
-- without the cursor, so everything waits until it closes, except for a move between the pictures.
local function IsBlocked()
	local editor = GamepadActionBarEditFrame
	return InCombatLockdown() or GetCursorInfo() ~= nil or editor.activeMode == "PLACE_OR_CLEAR_HELD_ACTION"
		or editor:IsShown() and not isMoving
end

-- Fills the groups that the filter accepts, and remembers the result unless a source was still loading.
local function FillGroups(firstOfBar1, isIncluded, getSlot)
	local take, fill = CreateReader(firstOfBar1)
	local isComplete = true
	for _, group in ipairs(ns.GROUPS) do
		if isIncluded(group) then
			isComplete = FillGroup(group, take, fill, function(position) return getSlot(group, position) end) and isComplete
		end
	end
	for _, cell in ipairs(fill.cells) do
		cell.bar = fill.bars[cell.source == "CLASS" and "BAR3" or cell.source]
	end
	if isComplete then
		table.insert(lastFills, fill)
	end
end

-- Puts back what the gamepad bars held before the first fill, except in groups that are left as they are.
local function Restore()
	local db = GamepadAutoBarsCharDB
	if not next(db.backup) or not ns.AreMacrosLoaded() then
		return
	end
	for slot, action in pairs(db.backup) do
		if GamepadAutoBarsDB.sources[action.group] == "MANUAL" then
			db.backup[slot] = nil
		end
	end
	for slot, action in pairs(db.backup) do
		local isCopied = Write(slot, action)
		if not isCopied then
			ns.Say("one action that the gamepad bars held before is no longer available. Its button stays empty.")
		end
		-- Otherwise Write is waiting for an item's data, and tries again.
		if not isCopied or IsSame(Read(slot), action) then
			db.backup[slot] = nil
		end
	end
	if db.stanceBar then
		C_CVar.SetCVar(STANCE_CVAR, db.stanceBar)
		db.stanceBar = nil
	end
	if not next(db.backup) then
		ns.Say("the gamepad bars are back as they were.")
	end
end

-- Returns the gamepad button that the held action was dropped on, or nil.
local function FindDropped()
	if not held or GetActionInfo(held.slot) then
		return nil
	end
	for _, fill in ipairs(lastFills or {}) do
		for _, cell in ipairs(fill.cells) do
			if ns.HasChanged(cell) and IsSame(Read(cell.slot), held.action) then
				return cell.slot
			end
		end
	end
end

-- Puts back an action that was dropped on a gamepad button, which the next fill would overwrite.
local function ReturnHeld()
	local dropped = FindDropped()
	if dropped then
		PickupAction(dropped)
		PlaceAction(held.slot)
		ClearCursor()
		hasEdits = false
		ns.Say("that change was undone. Drop a picture on another picture.")
	end
	held = nil
end

local function Update()
	scheduled = nil
	waiting = IsBlocked()
	if not waiting then
		isMoving = false
		ReturnHeld()
	end
	-- Empty bars everywhere mean that WoW has not loaded them yet.
	if waiting or not HasActions() then
		return
	end
	if not GamepadAutoBarsDB.autoBars then
		lastFills, hasEdits = nil, false
		Restore()
		return
	end
	if hasEdits then
		local problem = ns.ApplyEdits(lastFills or {})
		if problem then
			ns.Say("that change was undone. " .. problem)
		end
	end
	lastFills, hasEdits = {}, false
	FillGroups(BARS.BAR1, function() return true end,
		function(group, position) return GetGamepadSlot(group.first + position) end)
	-- In a form or stance, its own bar takes the place of the RT bar, as it does for Action Bar 1.
	if not GamepadAutoBarsCharDB.stanceBar then
		GamepadAutoBarsCharDB.stanceBar = C_CVar.GetCVar(STANCE_CVAR)
		C_CVar.SetCVar(STANCE_CVAR, tostring(Enum.GamepadStanceBarOverride.Page1RightBar))
	end
	local stance = C_ActionBar.HasBonusActionBar()
		and C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance()
	if stance then
		FillGroups((C_ActionBar.GetBonusBarIndex() - 1) * ns.BUTTONS_PER_BAR + 1,
			function(group) return group.isStanceBar end,
			function(_, position) return stance + position - 1 end)
	end
	ns.UpdatePictures()
end

-- Takes an action off a normal bar onto the cursor. The gamepad buttons that show it are cleared first: if one holds it
-- later, it was dropped there.
local function PickUp(slot, action)
	for _, fill in ipairs(lastFills or {}) do
		for _, cell in ipairs(fill.cells) do
			if cell.action.slot == slot then
				Write(cell.slot, {})
				cell.actual = {}
			end
		end
	end
	held = { slot = slot, action = action }
	PickupAction(slot)
	isMoving = true
end

-- Takes the action that a slot of a normal bar will hold. The changes made in the editor so far are applied first, so
-- that they and the move cannot undo each other. Until then the action is still in the slot named by from.
local function Take(slot, from)
	local action = from and Read(from) or {}
	isMoving = true
	if IsBlocked() then
		isMoving = false
		return
	end
	hasEdits = true
	Update()
	-- The slot holds another action now if a change was undone.
	if action.kind and IsSame(Read(slot), action) then
		PickUp(slot, action)
	end
end

-- Places the cursor's action on a normal bar. An action that was there is taken in its place. It waits in the slot that
-- the first one left while the gamepad bars are filled.
local function Place(slot)
	isMoving = true
	if FindDropped() then
		ClearCursor() -- Only a copy from the gamepad button
		Update()
		return
	end
	PlaceAction(slot)
	if GetCursorInfo() and held and not GetActionInfo(held.slot) then
		local free = held.slot
		PlaceAction(free)
		Take(free, free)
	else
		Update()
	end
end

-- Takes the action of a picture onto the cursor, or places the cursor's action there.
function ns.MoveAction(slot, from)
	if not GetCursorInfo() then
		Take(slot, from)
	elseif not InCombatLockdown() then
		Place(slot)
	end
end

-- Returns all normal bars by number, then the bar of the current form. Each comes with what it will hold once the
-- changes made in the editor are applied. Returns nothing while the gamepad bars are not filled.
function ns.GetBars()
	local filled, bars = {}, {}
	local previews = ns.PreviewEdits(lastFills or {})
	for _, fill in ipairs(lastFills or {}) do
		for _, bar in pairs(fill.bars) do
			filled[bar.first] = filled[bar.first] or { name = bar.name, first = bar.first, preview = previews[bar] }
		end
	end
	if not lastFills or #lastFills == 0 then
		return bars
	end
	for number = 1, 8 do
		local first = BARS["BAR" .. number]
		local bar = filled[first] or { name = "Action Bar " .. number, first = first, preview = {} }
		filled[first] = nil
		for slot = first, first + ns.BUTTONS_PER_BAR - 1 do
			bar.preview[slot] = bar.preview[slot] or { from = slot }
		end
		table.insert(bars, bar)
	end
	local _, formBar = next(filled)
	table.insert(bars, formBar)
	return bars
end

function ns.ScheduleUpdate()
	if not scheduled then
		scheduled = true
		C_Timer.After(0.5, Update)
	end
end

-- The gamepad's own slots come after those of every normal, form and totem bar.
local function IsSource(slot)
	return slot < GetGamepadSlot(1)
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, slot)
	if event == "PLAYER_LOGIN" then
		-- The options are for the whole account. What the gamepad bars held before belongs to each character.
		GamepadAutoBarsCharDB = GamepadAutoBarsCharDB or {}
		GamepadAutoBarsCharDB.backup = GamepadAutoBarsCharDB.backup or {}
		GamepadAutoBarsDB = GamepadAutoBarsDB or {}
		local db = GamepadAutoBarsDB
		for key, default in pairs(ns.CHECKBOX_DEFAULTS) do
			if db[key] == nil then
				db[key] = default
			end
		end
		db.sources = db.sources or {}
		db.macros = db.macros or {} -- What the addon last gave each macro it made
		for _, group in ipairs(ns.GROUPS) do
			db.sources[group.id] = db.sources[group.id] or group.default
		end
		db.consumableOrder = db.consumableOrder or { unpack(ns.DEFAULT_CONSUMABLE_ORDER) }
		db.commands = db.commands or { unpack(ns.DEFAULT_COMMANDS) }
		db.petCommands = db.petCommands or { unpack(ns.DEFAULT_PET_COMMANDS) }
		for _, name in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "UPDATE_BONUS_ACTIONBAR",
			"PLAYER_REGEN_ENABLED", "CURSOR_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP",
			"SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORMS", "UPDATE_MULTI_CAST_ACTIONBAR" }) do
			frame:RegisterEvent(name)
		end
		GamepadActionBarEditFrame:HookScript("OnHide", function(editor)
			-- WoW keeps this type when the editor closes while it holds an action, which has then left its button.
			local isHolding = (editor.displayedActionType or "NONE") ~= "NONE"
			if isHolding and db.autoBars then
				ns.Say("your changes were undone, because you were still moving an action.")
			end
			hasEdits = not isHolding
			ns.ScheduleUpdate()
		end)
	elseif event == "PLAYER_REGEN_ENABLED" or event == "CURSOR_CHANGED" then
		if waiting then
			ns.ScheduleUpdate()
		end
	elseif event ~= "ACTIONBAR_SLOT_CHANGED" or IsSource(slot) then
		ns.ScheduleUpdate()
	end
end)
