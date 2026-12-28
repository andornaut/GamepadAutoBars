-- Picks up to four consumables, in the order of kinds that the options name.
local _, ns = ...

ns.CONSUMABLE_KINDS = {
	{ "POTIONS", "Potions (health, mana)" },
	{ "BANDAGES", "Combat items and bandages" }, -- Was only bandages, and saved options keep the name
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
	},
	BANDAGES = {
		{ name = "healthstone", directions = { LEFT, UP } },
		{ name = "power", directions = { UP, DOWN } },
		{ name = "bandage", directions = { LEFT, UP } },
		{ name = "effect", directions = { UP, DOWN } },
	},
	FOOD = { { name = "drink", directions = { DOWN } }, { name = "food", directions = { UP } } },
}

local SUBCLASSES = Enum.ItemConsumableSubclass
local BUFFS = { [SUBCLASSES.Elixir] = true, [SUBCLASSES.Flasksphials] = true, [SUBCLASSES.Scroll] = true }
-- The classes that can use a type. Any class can use a type that is not here.
local USERS = {
	manaPotion = { DRUID = true, HUNTER = true, MAGE = true, PALADIN = true, PRIEST = true, SHAMAN = true,
		WARLOCK = true },
	energy = { DRUID = true, ROGUE = true },
	rage = { DRUID = true, WARRIOR = true },
}
USERS.drink = USERS.manaPotion
-- WoW must also say that the character can use these. Bandages need First Aid, and some others are for one class.
local CHECKED = { bandage = true, energy = true, rage = true, effect = true, buff = true }
-- The types of core items by item ID, so that they work in every language and without a description.
local KNOWN = {}
local function Know(types, ids)
	for _, id in ipairs(ids) do
		KNOWN[id] = types
	end
end
Know({ "healthPotion" }, { 118, 858, 929, 1710, 3928, 4596, 13446, 17348, 17349, 18839 })
Know({ "manaPotion" }, { 2455, 3385, 3827, 6149, 13443, 13444, 17351, 17352, 18841 })
Know({ "healthPotion", "manaPotion" }, { 2456, 9144, 18253 }) -- Rejuvenation and Wildvine Potions
Know({ "healthstone" }, { 5509, 5510, 5511, 5512, 9421, 19004, 19005, 19006, 19007, 19008, 19009, 19010, 19011, 19012,
	19013 })
Know({ "effect" }, { 12190, 20002 }) -- Dreamless Sleep Potions restore health and mana, but only while you sleep

local requested = {}

-- Finds one of WoW's own words, such as MANA, in a description in the same language. Not inside a longer word, so
-- "rage" is not in "average".
local function HasWord(text, word)
	return (" " .. text .. " "):find("%A" .. word:lower() .. "%A") ~= nil
end

-- Scrolls, elixirs and the like last for minutes or hours. Food, heals and combat effects last for seconds.
local function IsBuff(text)
	return text:find("%d+ min") ~= nil or text:find("%d+ hour") ~= nil
end

-- Returns the types of a consumable from its description: those with a place of their own on the D-pad, "energy",
-- "rage", "effect" for what else helps in a fight, or "buff".
local function GetTypes(item, text)
	local isPotion = item.subclass == SUBCLASSES.Potion
	local isFood = item.subclass == SUBCLASSES.Fooddrink or text:find("seated")
	local types = {}
	local restores = text:find("restores")
	if not GetLocale():find("^en") then
		restores = isFood or isPotion and not IsBuff(text)
	end
	if restores then
		if HasWord(text, HEALTH) or text:find("life") and not text:find("cost of") then
			table.insert(types, isFood and "food" or isPotion and "healthPotion" or "healthstone")
		end
		if HasWord(text, MANA) then
			table.insert(types, isFood and "drink" or "manaPotion")
		end
	end
	if #types > 0 then
		return types
	elseif not isFood and HasWord(text, ENERGY) then
		return { "energy" }
	elseif not isFood and HasWord(text, RAGE) then
		return { "rage" }
	elseif IsBuff(text) then
		return { "buff" }
	elseif not isFood and text:find("%d+ sec") then
		return { "effect" }
	end
	return { BUFFS[item.subclass] and "buff" or isPotion and "effect" or nil }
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

-- The highest tier comes first. Does not depend on the order of the bags, so sorting them moves nothing on the D-pad.
local function IsBefore(a, b)
	if a.level ~= b.level then
		return a.level > b.level
	end
	return a.id > b.id
end

-- Returns a list of usable items for each type, the best first, or nil while WoW is loading data.
local function FindItems()
	local lists, isLoading = {}, false
	local _, class = UnitClass("player")
	for _, item in ipairs(GetBagConsumables()) do
		local _, _, _, level, minLevel = C_Item.GetItemInfo(item.id)
		local types = KNOWN[item.id] or item.subclass == SUBCLASSES.Bandage and { "bandage" }
		local text = not types and (C_Spell.GetSpellDescription(item.spell) or ""):lower()
		if not minLevel or text == "" then
			isLoading = RequestData(item) or isLoading
		elseif minLevel <= UnitLevel("player") then
			item.level = level
			for _, itemType in ipairs(types or GetTypes(item, text)) do
				local canUse = not USERS[itemType] or USERS[itemType][class]
				if canUse and (not CHECKED[itemType] or C_Item.IsUsableItem(item.id)) then
					local name = (itemType == "energy" or itemType == "rage") and "power" or itemType
					lists[name] = lists[name] or {}
					table.insert(lists[name], item)
				end
			end
		end
	end
	if isLoading then
		return nil
	end
	for _, list in pairs(lists) do
		table.sort(list, IsBefore)
	end
	return lists
end

-- Returns the actions for D-pad up, right, down and left.
function ns.GetConsumables()
	local lists = FindItems()
	if not lists then
		C_Timer.After(2, ns.ScheduleUpdate)
		return nil
	end
	local actions, used, free = {}, {}, 4
	local function Place(item, directions)
		for _, direction in ipairs(directions) do
			if not actions[direction] and not used[item.id] then
				used[item.id] = true
				actions[direction] = { kind = "item", id = item.id }
				free = free - 1
			end
		end
	end
	local function GetNext(name)
		for _, item in ipairs(lists[name] or {}) do
			if not used[item.id] then
				return item
			end
		end
	end
	local anywhere = { UP, RIGHT, DOWN, LEFT }
	-- Places the next item of each type in a kind. When there are too few free directions, the last types go without.
	local function PlaceKind(kind)
		local present = {}
		for _, itemType in ipairs(TYPES[kind] or {}) do
			local item = GetNext(itemType.name)
			if item and #present < free then
				table.insert(present, { item = item, directions = itemType.directions })
			end
		end
		for _, entry in ipairs(present) do
			Place(entry.item, entry.directions)
		end
		for _, entry in ipairs(present) do
			Place(entry.item, anywhere)
		end
		for _, item in ipairs(kind == "BUFFS" and lists.buff or {}) do
			Place(item, anywhere)
		end
	end
	-- Every kind gets its best items before any kind gets its next best.
	local before
	repeat
		before = free
		local seen = {}
		for _, kind in ipairs(GamepadAutoBarsDB.consumableOrder) do
			if not seen[kind] then
				seen[kind] = true
				PlaceKind(kind)
			end
		end
	until free == 0 or free == before
	for _, direction in ipairs(anywhere) do
		actions[direction] = actions[direction] or {}
	end
	return actions
end
