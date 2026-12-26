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
			actions[index] = kind == "spell" and { kind = kind, id = id } or nil
		end
		return actions
	end
	local travel
	for index = 1, GetNumShapeshiftForms() do
		local spell = select(4, GetShapeshiftFormInfo(index))
		if spell == TRAVEL_FORM then
			travel = { kind = "spell", id = spell } -- Last, because a back button has it too
		elseif spell then
			table.insert(actions, { kind = "spell", id = spell })
		end
	end
	table.insert(actions, travel)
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

-- Returns what acts on the world first (Fishing), then profession windows, then their camping windows.
function ns.GetTradeSkills()
	local groups, names = { {}, {}, {} }, {}
	local professions = { GetProfessions() }
	for index = 1, select("#", GetProfessions()) do
		if professions[index] then
			AddProfession(professions[index], groups, names)
		end
	end
	local actions = {}
	for _, group in ipairs(groups) do
		for _, action in ipairs(group) do
			table.insert(actions, action)
		end
	end
	return actions, names
end
