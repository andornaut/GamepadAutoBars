-- Lists the abilities that WoW shows outside the action bars: class controls and trade skills.
local _, ns = ...

local FIRST_TOTEM_SLOT, TOTEMS = 133, 4
local TRAVEL_FORM = 783

-- Returns totems, forms, stances or auras by position. A totem kind that has not been learned leaves a gap.
function ns.GetClassAbilities()
	local actions = {}
	if HasMultiCastActionBar() then
		for index = 1, TOTEMS do
			local kind, id = GetActionInfo(FIRST_TOTEM_SLOT + index - 1)
			actions[index] = kind == "spell" and { kind = kind, id = id } or {}
		end
		return actions
	end
	local travel
	for index = 1, GetNumShapeshiftForms() do
		local spell = select(4, GetShapeshiftFormInfo(index))
		if spell == TRAVEL_FORM then
			travel = { kind = "spell", id = spell }
		elseif spell then
			table.insert(actions, { kind = "spell", id = spell })
		end
	end
	table.insert(actions, travel) -- Travel Form goes after the other forms
	return actions
end

-- Sorts a profession's abilities into groups: what acts on the world, its window, then the rest. Notes their names.
local function AddProfession(index, groups, names)
	local profession, _, _, _, count, offset = GetProfessionInfo(index)
	for item = offset + 1, offset + count do
		local info = C_SpellBook.GetSpellBookItemInfo(item, Enum.SpellBookSpellBank.Player)
		local id = info and (info.spellID or info.actionID)
		local spell = id and C_Spell.GetSpellInfo(id)
		if spell and not info.isPassive then
			local isAction = spell.castTime > 0 or spell.maxRange > 0
			local group = isAction and 1 or info.name == profession and 2 or 3
			table.insert(groups[group], { kind = "spell", id = id })
			names[info.name] = true
		end
	end
end

local function AddProfessions(groups, names, ...)
	for index = 1, select("#", ...) do
		local profession = select(index, ...)
		if profession then
			AddProfession(profession, groups, names)
		end
	end
end

-- Whether WoW allows the skill now: Fishing needs a fishing pole in hand. Having too little mana does not count.
local function IsAvailable(action)
	local isUsable, isShortOfPower = C_Spell.IsSpellUsable(action.id)
	return isUsable or isShortOfPower
end

-- Order world actions first, then profession windows, then other skills. Unavailable skills come last.
-- Include their names so the trade skill filter can still skip them on normal bars.
function ns.GetTradeSkills()
	local groups, names = { {}, {}, {} }, {}
	AddProfessions(groups, names, GetProfessions())
	local actions, unavailable = {}, {}
	for _, group in ipairs(groups) do
		for _, action in ipairs(group) do
			table.insert(IsAvailable(action) and actions or unavailable, action)
		end
	end
	for _, action in ipairs(unavailable) do
		table.insert(actions, action)
	end
	return actions, names
end
