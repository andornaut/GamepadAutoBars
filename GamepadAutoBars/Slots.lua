-- Reads, compares and writes the actions in WoW's action slots.
local _, ns = ...

local requested = {}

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

-- A failed pickup leaves the slot empty and returns false. A pending item retry returns true without changing it.
function ns.Write(slot, action)
	if ns.IsSame(ns.Read(slot), action) then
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
