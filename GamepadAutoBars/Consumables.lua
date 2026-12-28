-- Picks up to four consumables. The options name a kind for each button, and an order of kinds for buttons left empty.
local _, ns = ...

ns.CONSUMABLE_KINDS = {
	{ "POTIONS", "Health and mana potions" },
	{ "BANDAGES", "Combat items and bandages" }, -- Was only bandages, and saved options keep the name
	{ "FOOD", "Food and drink" },
	{ "BUFFS", "Other" }, -- Was only scrolls and elixirs
	{ "NONE", "None" },
}
ns.DEFAULT_CONSUMABLE_BUTTONS = { "BANDAGES", "POTIONS", "BANDAGES", "POTIONS" } -- Top, right, bottom and left
ns.DEFAULT_CONSUMABLE_ORDER = { "POTIONS", "BANDAGES", "FOOD", "BUFFS" }

-- D-pad directions, in the order that a kind fills them.
local UP, RIGHT, DOWN, LEFT = 1, 2, 3, 4
-- The types in each kind, the most important first, and the direction that a type prefers among those of its kind.
-- Only types whose items do different things can get several buttons. Two mana potions, for example, share a cooldown.
local TYPES = {
	POTIONS = { { name = "manaPotion", direction = RIGHT }, { name = "healthPotion", direction = LEFT } },
	BANDAGES = { { name = "healthstone" }, { name = "power" }, { name = "bandage" } },
	FOOD = { { name = "drink", direction = DOWN }, { name = "food", direction = UP } },
	BUFFS = { { name = "buff", isMany = true }, { name = "effect", isMany = true } },
	NONE = {},
}

-- What each type is called, and its kind.
local NAMES = {
	manaPotion = { "mana potion", "Health and mana potions" },
	healthPotion = { "healing potion", "Health and mana potions" },
	healthstone = { "Healthstone", "Combat items and bandages" },
	energy = { "item that gives energy", "Combat items and bandages" },
	rage = { "item that gives rage", "Combat items and bandages" },
	bandage = { "bandage", "Combat items and bandages" },
	effect = { "item with a short effect", "Other" },
	drink = { "drink", "Food and drink" },
	food = { "food", "Food and drink" },
	buff = { "scroll or elixir", "Other" },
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
-- Items that only work in battlegrounds. IsRestricted finds other restrictions by the English description.
local RESTRICTED = {}
for _, id in ipairs({ 17348, 17349, 17351, 17352, 19060, 19061, 19062, 19066, 19067, 19068, 19307, 20062, 20063, 20064,
	20065, 20066, 20067, 20222, 20223, 20224, 20225, 20226, 20227, 20232, 20234, 20235, 20237, 20243, 20244 }) do
	RESTRICTED[id] = true
end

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

-- Whether an item has a restriction that the add-on does not check, such as a place or a kind of target.
local function IsRestricted(id, text)
	return RESTRICTED[id] == true or HasWord(text, "only") or text:find("cannot be used") ~= nil
		or text:find("can't be used") ~= nil or text:find("not usable") ~= nil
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

-- Returns each consumable in the bags once. WoW names no spell for some.
local function GetBagConsumables()
	local items, seen = {}, {}
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local id = C_Container.GetContainerItemID(bag, slot)
			local _, _, subclassName, _, _, class, subclass = C_Item.GetItemInfoInstant(id or 0)
			local _, spell = C_Item.GetItemSpell(id or 0)
			if class == Enum.ItemClass.Consumable and not seen[id] then
				seen[id] = true
				table.insert(items, { id = id, subclass = subclass, subclassName = subclassName, spell = spell })
			end
		end
	end
	return items
end

local function RequestData(item)
	C_Item.RequestLoadItemDataByID(item.id)
	C_Spell.RequestLoadSpellData(item.spell)
end

-- Asks for an item's data once, so an item without a description cannot hold up the others. Returns whether it asked.
local function RequestDataOnce(item)
	if requested[item.id] then
		return false
	end
	requested[item.id] = true
	RequestData(item)
	return true
end

-- The highest tier comes first. Does not depend on the order of the bags, so sorting them moves nothing on the D-pad.
local function IsBefore(a, b)
	if a.level ~= b.level then
		return a.level > b.level
	end
	return a.id > b.id
end

local function CanClassUse(itemType)
	return not USERS[itemType] or USERS[itemType][select(2, UnitClass("player"))] == true
end

-- Potions with a restriction count as other items, so that they do not take the place of potions that always work.
local function MoveRestricted(types)
	for _, itemType in ipairs(types) do
		if itemType == "manaPotion" or itemType == "healthPotion" then
			return { "effect" }
		end
	end
	return types
end

-- Returns the types that an item was recognized as, those that the character can use, and why there are none of the
-- latter. Returns nil while WoW has no data for the item.
local function Classify(item)
	if not item.spell then
		return {}, {}
	end
	local _, _, _, level, minLevel = C_Item.GetItemInfo(item.id)
	local types = KNOWN[item.id] or item.subclass == SUBCLASSES.Bandage and { "bandage" }
	local text = (C_Spell.GetSpellDescription(item.spell) or ""):lower()
	if not minLevel or not types and text == "" then
		return nil
	end
	item.level, item.isRestricted = level, IsRestricted(item.id, text)
	types = types or GetTypes(item, text)
	if minLevel > UnitLevel("player") then
		return types, {}, "needs level " .. minLevel
	end
	local usable, problem = {}, nil
	for _, itemType in ipairs(types) do
		if not CanClassUse(itemType) then
			problem = "not for your class"
		elseif CHECKED[itemType] and not C_Item.IsUsableItem(item.id) then
			problem = "WoW says you can't use it"
		else
			table.insert(usable, itemType)
		end
	end
	if item.isRestricted then
		types, usable = MoveRestricted(types), MoveRestricted(usable)
	end
	return types, usable, #usable == 0 and problem or nil
end

-- Return nil when requesting new data. On retry, rank the available items even if some data is still missing.
-- The second result tells the caller whether it can report missing items.
local function FindItems()
	local lists, isLoading, isSure = {}, false, true
	for _, item in ipairs(GetBagConsumables()) do
		local types, usable = Classify(item)
		isSure = isSure and types ~= nil and item.spell ~= nil
		if not types then
			isLoading = RequestDataOnce(item) or isLoading
		end
		for _, itemType in ipairs(usable or {}) do
			local name = (itemType == "energy" or itemType == "rage") and "power" or itemType
			lists[name] = lists[name] or {}
			table.insert(lists[name], item)
		end
	end
	if isLoading then
		return nil
	end
	for _, list in pairs(lists) do
		table.sort(list, IsBefore)
	end
	return lists, isSure
end

-- Names what the chosen kinds could show but the bags lack, or returns nil if they lack nothing.
local function DescribeMissing(lists)
	local missing, seen = {}, {}
	local function AddKind(kind)
		for _, itemType in ipairs(not seen[kind] and TYPES[kind] or {}) do
			local name = itemType.name
			if name == "buff" and not lists.buff then
				table.insert(missing, "scroll")
				table.insert(missing, "elixir")
			-- Energy, rage and short effects come from too many different items to name one to look for.
			elseif not lists[name] and name ~= "power" and name ~= "effect" and CanClassUse(name) then
				table.insert(missing, NAMES[name][1])
			end
		end
		seen[kind] = true
	end
	for _, kinds in ipairs({ GamepadAutoBarsDB.consumableButtons, GamepadAutoBarsDB.consumableOrder }) do
		for _, kind in ipairs(kinds) do
			AddKind(kind)
		end
	end
	local last = table.remove(missing)
	if last then
		local others = table.concat(missing, ", ")
		return ("Found no usable %s in your bags."):format(others ~= "" and others .. " or " .. last or last)
	end
end

-- Prints how the add-on reads each consumable in the bags, by item ID.
function ns.PrintConsumables()
	local items = GetBagConsumables()
	table.sort(items, function(a, b) return a.id < b.id end)
	ns.Say(#items > 0 and "these consumables are in your bags." or "there are no consumables in your bags.")
	for _, item in ipairs(items) do
		local types, _, problem = Classify(item)
		local names = {}
		for _, itemType in ipairs(types or {}) do
			table.insert(names, ("%s (%s)"):format(unpack(NAMES[itemType])))
		end
		local result = #names > 0 and table.concat(names, ", ") or "not recognized"
		if not types then
			-- Not noted as requested, because the next fill must still wait for it.
			RequestData(item)
			result = "still loading, try again soon"
		elseif not item.spell then
			result = "not recognized, WoW gives no effect for it"
		elseif problem then
			result = result .. " · skipped, " .. problem
		elseif item.isRestricted then
			result = result .. " · ranked last in its kind, only works in some situations"
		end
		local name, link = C_Item.GetItemInfo(item.id)
		print(("%d %s · %s (%d) · %s"):format(item.id, link or name or "?", item.subclassName or "?", item.subclass, result))
	end
end

-- Returns the items of a kind in the order in which they get buttons: the best of each type, then the next best of the
-- types that can have several, and those with a restriction after all others.
local function RankItems(lists, kind)
	local ranking, seen, hasType = {}, {}, {}
	local function AddNext(itemType, isRestricted)
		if hasType[itemType.name] and not itemType.isMany then
			return
		end
		for _, item in ipairs(lists[itemType.name] or {}) do
			if not seen[item.id] and item.isRestricted == isRestricted then
				seen[item.id], hasType[itemType.name] = true, true
				table.insert(ranking, { id = item.id, direction = itemType.direction })
				return
			end
		end
	end
	for _, isRestricted in ipairs({ false, true }) do
		local before
		repeat
			before = #ranking
			for _, itemType in ipairs(TYPES[kind] or {}) do -- Saved options can hold a kind that no longer exists
				AddNext(itemType, isRestricted)
			end
		until #ranking == before
	end
	return ranking
end

-- Returns the actions for D-pad up, right, down and left, and what the bags lack if that is certain.
function ns.GetConsumables()
	local lists, isSure = FindItems()
	if not lists then
		C_Timer.After(2, ns.ScheduleUpdate)
		return nil
	end
	local buttons = GamepadAutoBarsDB.consumableButtons
	local actions, used = {}, {}
	-- Puts the best unused items of a kind on the empty buttons that isIncluded accepts.
	local function Fill(kind, isIncluded)
		local free, isFree, chosen = {}, {}, {}
		for direction = UP, LEFT do
			if not actions[direction] and isIncluded(buttons[direction]) then
				table.insert(free, direction)
				isFree[direction] = true
			end
		end
		for _, entry in ipairs(RankItems(lists, kind)) do
			if #chosen < #free and not used[entry.id] then
				used[entry.id] = true
				table.insert(chosen, entry)
			end
		end
		local others = {}
		for _, entry in ipairs(chosen) do
			local action = { kind = "item", id = entry.id }
			if isFree[entry.direction] and not actions[entry.direction] then
				actions[entry.direction] = action
			else
				table.insert(others, action)
			end
		end
		for _, direction in ipairs(free) do
			actions[direction] = actions[direction] or table.remove(others, 1)
		end
	end
	for direction = UP, LEFT do
		Fill(buttons[direction], function(kind) return kind == buttons[direction] end)
	end
	for _, kind in ipairs(GamepadAutoBarsDB.consumableOrder) do
		Fill(kind, function(buttonKind) return buttonKind ~= "NONE" end)
	end
	local isShort = false
	for direction = UP, LEFT do
		isShort = isShort or not actions[direction] and buttons[direction] ~= "NONE"
		actions[direction] = actions[direction] or {}
	end
	return actions, isShort and isSure and DescribeMissing(lists) or nil
end
