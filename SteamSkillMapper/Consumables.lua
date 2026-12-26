-- Picks up to four consumables, in the order of groups that the options name.
local _, ns = ...

ns.CONSUMABLE_GROUPS = {
	{ "POTIONS", "Potions" },
	{ "BANDAGES", "Bandages" },
	{ "FOOD", "Food and drink" },
	{ "BUFFS", "Scrolls and elixirs" },
	{ "OTHER", "Other items" },
	{ "NONE", "Nothing" },
}
ns.DEFAULT_CONSUMABLE_ORDER = { "POTIONS", "BANDAGES", "FOOD", "BUFFS", "OTHER" }

-- D-pad directions, in the order that groups fill them.
local UP, RIGHT, DOWN, LEFT = 1, 2, 3, 4
-- The kinds in each group and the directions that suit them. Any free direction takes what does not fit there.
local KINDS = {
	POTIONS = { { "healthPotion", LEFT }, { "manaPotion", RIGHT }, { "healthstone", LEFT, UP } },
	BANDAGES = { { "bandage", LEFT, UP } },
	FOOD = { { "food", UP }, { "drink", DOWN } },
}

local requested = {}

-- Scrolls, elixirs and the like last for minutes or hours. Food, heals and combat effects last for seconds.
local function IsBuff(text)
	return text:find("%d+ min") ~= nil or text:find("%d+ hour") ~= nil
end

-- Returns the kinds of a consumable that have a place of their own on the D-pad.
local function GetKinds(subclass, text)
	if subclass == Enum.ItemConsumableSubclass.Bandage then
		return { "bandage" }
	end
	local kinds = {}
	if text:find("restores") then
		local isSeated = text:find("seated")
		if text:find("health") or text:find("life") then
			local isPotion = subclass == Enum.ItemConsumableSubclass.Potion
			table.insert(kinds, isSeated and "food" or isPotion and "healthPotion" or "healthstone")
		end
		if text:find("mana") then
			table.insert(kinds, isSeated and "drink" or "manaPotion")
		end
	end
	return kinds
end

-- Returns the best item of each kind and lists of the other consumables by group, or nil while WoW is loading data.
local function FindItems()
	local best, buffs, others, seen, isLoading = {}, {}, {}, {}, false
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local id = C_Container.GetContainerItemID(bag, slot)
			local class, subclass = select(6, C_Item.GetItemInfoInstant(id or 0))
			local _, spell = C_Item.GetItemSpell(id or 0)
			if class == Enum.ItemClass.Consumable and spell and not seen[id] then
				seen[id] = true
				local minLevel = select(5, C_Item.GetItemInfo(id))
				local text = (C_Spell.GetSpellDescription(spell) or ""):lower()
				if not minLevel or text == "" then
					-- Asked for once, so an item without a description cannot hold up the others.
					if not requested[id] then
						requested[id] = true
						isLoading = true
						C_Item.RequestLoadItemDataByID(id)
						C_Spell.RequestLoadSpellData(spell)
					end
				elseif minLevel <= UnitLevel("player") then
					local kinds = GetKinds(subclass, text)
					local amount = tonumber((text:gsub(",", ""):match("%d+"))) or 0
					for _, kind in ipairs(kinds) do
						local isUsable = kind ~= "bandage" or C_Item.IsUsableItem(id)
						if isUsable and (not best[kind] or amount > best[kind].amount) then
							best[kind] = { id = id, amount = amount }
						end
					end
					if #kinds == 0 and C_Item.IsUsableItem(id) then
						table.insert(IsBuff(text) and buffs or others, { id = id, level = minLevel })
					end
				end
			end
		end
	end
	if isLoading then
		return nil
	end
	-- Does not depend on the order of the bags, so sorting them moves nothing on the D-pad.
	for _, list in ipairs({ buffs, others }) do
		table.sort(list, function(a, b)
			if a.level ~= b.level then
				return a.level > b.level
			end
			return a.id > b.id
		end)
	end
	return best, { BUFFS = buffs, OTHER = others }
end

-- Returns the actions for D-pad up, right, down and left.
function ns.GetConsumables()
	local best, lists = FindItems()
	if not best then
		C_Timer.After(2, ns.ScheduleSync)
		return nil
	end
	local actions, used = {}, {}
	local function Place(id, directions)
		for _, direction in ipairs(directions) do
			if not actions[direction] and not used[id] then
				used[id] = true
				actions[direction] = { kind = "item", id = id }
			end
		end
	end
	local anywhere = { UP, RIGHT, DOWN, LEFT }
	for _, group in ipairs(SteamSkillMapperCharDB.consumableOrder) do
		local kinds = KINDS[group] or {}
		for _, kind in ipairs(kinds) do
			if best[kind[1]] then
				Place(best[kind[1]].id, { select(2, unpack(kind)) })
			end
		end
		for _, kind in ipairs(kinds) do
			if best[kind[1]] then
				Place(best[kind[1]].id, anywhere)
			end
		end
		for _, item in ipairs(lists[group] or {}) do
			Place(item.id, anywhere)
		end
	end
	for _, direction in ipairs(anywhere) do
		actions[direction] = actions[direction] or {}
	end
	return actions
end
