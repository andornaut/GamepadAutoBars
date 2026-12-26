-- Picks up to four consumables, in the order of kinds that the options name.
local _, ns = ...

ns.CONSUMABLE_KINDS = {
	{ "POTIONS", "Potions" },
	{ "BANDAGES", "Bandages" },
	{ "FOOD", "Food and drink" },
	{ "BUFFS", "Scrolls and elixirs" },
	{ "OTHER", "Other items" },
	{ "NONE", "Nothing" },
}
ns.DEFAULT_CONSUMABLE_ORDER = { "POTIONS", "BANDAGES", "FOOD", "BUFFS", "OTHER" }

-- D-pad directions, in the order that kinds fill them.
local UP, RIGHT, DOWN, LEFT = 1, 2, 3, 4
-- The types in each kind and the directions that suit them. Any free direction takes what does not fit there.
local TYPES = {
	POTIONS = { { "healthPotion", LEFT }, { "manaPotion", RIGHT }, { "healthstone", LEFT, UP } },
	BANDAGES = { { "bandage", LEFT, UP } },
	FOOD = { { "food", UP }, { "drink", DOWN } },
}

local requested = {}

-- Scrolls, elixirs and the like last for minutes or hours. Food, heals and combat effects last for seconds.
local function IsBuff(text)
	return text:find("%d+ min") ~= nil or text:find("%d+ hour") ~= nil
end

-- Returns the types of a consumable that have a place of their own on the D-pad.
local function GetTypes(subclass, text)
	if subclass == Enum.ItemConsumableSubclass.Bandage then
		return { "bandage" }
	end
	local types = {}
	if text:find("restores") then
		local isSeated = text:find("seated")
		if text:find("health") or text:find("life") then
			local isPotion = subclass == Enum.ItemConsumableSubclass.Potion
			table.insert(types, isSeated and "food" or isPotion and "healthPotion" or "healthstone")
		end
		if text:find("mana") then
			table.insert(types, isSeated and "drink" or "manaPotion")
		end
	end
	return types
end

-- Returns the best item of each type and lists of the other consumables by kind, or nil while WoW is loading data.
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
					local types = GetTypes(subclass, text)
					local amount = tonumber((text:gsub(",", ""):match("%d+"))) or 0
					for _, itemType in ipairs(types) do
						local isUsable = itemType ~= "bandage" or C_Item.IsUsableItem(id)
						if isUsable and (not best[itemType] or amount > best[itemType].amount) then
							best[itemType] = { id = id, amount = amount }
						end
					end
					if #types == 0 and C_Item.IsUsableItem(id) then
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
		C_Timer.After(2, ns.ScheduleUpdate)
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
	for _, kind in ipairs(SteamSkillMapperCharDB.consumableOrder) do
		local types = TYPES[kind] or {}
		for _, itemType in ipairs(types) do
			if best[itemType[1]] then
				Place(best[itemType[1]].id, { select(2, unpack(itemType)) })
			end
		end
		for _, itemType in ipairs(types) do
			if best[itemType[1]] then
				Place(best[itemType[1]].id, anywhere)
			end
		end
		for _, item in ipairs(lists[kind] or {}) do
			Place(item.id, anywhere)
		end
	end
	for _, direction in ipairs(anywhere) do
		actions[direction] = actions[direction] or {}
	end
	return actions
end
