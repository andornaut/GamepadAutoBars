-- Picks up to four consumables, in the order of kinds that the options name.
local _, ns = ...

ns.CONSUMABLE_KINDS = {
	{ "POTIONS", "Potions (health, mana, energy)" },
	{ "BANDAGES", "Bandages" },
	{ "FOOD", "Food and drink" },
	{ "BUFFS", "Scrolls and elixirs" },
	{ "NONE", "None" },
}
ns.DEFAULT_CONSUMABLE_ORDER = { "POTIONS", "BANDAGES", "FOOD", "BUFFS" }

-- D-pad directions, in the order that kinds fill them.
local UP, RIGHT, DOWN, LEFT = 1, 2, 3, 4
-- The types in each kind and the directions that suit them, the most important type first. Any free direction takes
-- what does not fit there.
local TYPES = {
	POTIONS = {
		{ name = "manaPotion", directions = { RIGHT } },
		{ name = "healthPotion", directions = { LEFT } },
		{ name = "healthstone", directions = { LEFT, UP } },
		{ name = "combatPotion", directions = { UP, DOWN } },
	},
	BANDAGES = { { name = "bandage", directions = { LEFT, UP } } },
	FOOD = { { name = "drink", directions = { DOWN } }, { name = "food", directions = { UP } } },
}

local requested = {}

-- Scrolls, elixirs and the like last for minutes or hours. Food, heals and combat effects last for seconds.
local function IsBuff(text)
	return text:find("%d+ min") ~= nil or text:find("%d+ hour") ~= nil
end

-- Energy and rage help some classes as mana does others.
local function IsPower(text)
	return text:find("%f[%a]energy%f[%A]") ~= nil or text:find("%f[%a]rage%f[%A]") ~= nil
end

-- Whether it helps in a fight, at once or for seconds.
local function IsCombatPotion(text)
	return not text:find("seated") and (IsPower(text) or not IsBuff(text) and text:find("%d+ sec") ~= nil)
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

-- Returns each consumable in the bags once.
local function GetBagConsumables()
	local items, seen = {}, {}
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local id = C_Container.GetContainerItemID(bag, slot)
			local class, subclass = select(6, C_Item.GetItemInfoInstant(id or 0))
			local _, spell = C_Item.GetItemSpell(id or 0)
			if class == Enum.ItemClass.Consumable and spell and not seen[id] then
				seen[id] = true
				table.insert(items, { id = id, subclass = subclass, spell = spell })
			end
		end
	end
	return items
end

-- Asks for an item's data once, so an item without a description cannot hold up the others. Returns whether it asked.
local function RequestData(item)
	if requested[item.id] then
		return false
	end
	requested[item.id] = true
	C_Item.RequestLoadItemDataByID(item.id)
	C_Spell.RequestLoadSpellData(item.spell)
	return true
end

local function KeepBest(best, itemType, id, amount)
	local isUsable = itemType ~= "bandage" or C_Item.IsUsableItem(id)
	if isUsable and (not best[itemType] or amount > best[itemType].amount) then
		best[itemType] = { id = id, amount = amount }
	end
end

-- Does not depend on the order of the bags, so sorting them moves nothing on the D-pad.
local function IsBefore(a, b)
	if a.isPower ~= b.isPower then
		return a.isPower
	end
	if a.level ~= b.level then
		return a.level > b.level
	end
	return a.id > b.id
end

-- Returns the best item of each type and a list of scrolls and elixirs, or nil while WoW is loading data.
local function FindItems()
	local best, potions, buffs, isLoading = {}, {}, {}, false
	for _, item in ipairs(GetBagConsumables()) do
		local minLevel = select(5, C_Item.GetItemInfo(item.id))
		local text = (C_Spell.GetSpellDescription(item.spell) or ""):lower()
		if not minLevel or text == "" then
			isLoading = RequestData(item) or isLoading
		elseif minLevel <= UnitLevel("player") then
			local types = GetTypes(item.subclass, text)
			local amount = tonumber((text:gsub(",", ""):match("%d+"))) or 0
			for _, itemType in ipairs(types) do
				KeepBest(best, itemType, item.id, amount)
			end
			if #types == 0 and C_Item.IsUsableItem(item.id) then
				local list = IsCombatPotion(text) and potions or IsBuff(text) and buffs
				if list then
					table.insert(list, { id = item.id, level = minLevel, isPower = IsPower(text) })
				end
			end
		end
	end
	if isLoading then
		return nil
	end
	table.sort(potions, IsBefore)
	table.sort(buffs, IsBefore)
	best.combatPotion = potions[1] -- Only one, to leave room for bandages and food
	return best, buffs
end

-- Returns the actions for D-pad up, right, down and left.
function ns.GetConsumables()
	local best, buffs = FindItems()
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
	for _, kind in ipairs(GamepadAutoBarsDB.consumableOrder) do
		local present = {}
		for _, itemType in ipairs(TYPES[kind] or {}) do
			if best[itemType.name] then
				table.insert(present, itemType)
			end
		end
		-- When there are too few free directions, the last types go without.
		local free = 0
		for _, direction in ipairs(anywhere) do
			free = free + (actions[direction] and 0 or 1)
		end
		for index = #present, free + 1, -1 do
			present[index] = nil
		end
		for _, itemType in ipairs(present) do
			Place(best[itemType.name].id, itemType.directions)
		end
		for _, itemType in ipairs(present) do
			Place(best[itemType.name].id, anywhere)
		end
		for _, item in ipairs(kind == "BUFFS" and buffs or {}) do
			Place(item.id, anywhere)
		end
	end
	for _, direction in ipairs(anywhere) do
		actions[direction] = actions[direction] or {}
	end
	return actions
end
