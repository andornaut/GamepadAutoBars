-- Says in a few words what a row of gamepad buttons holds, for the options.
local _, ns = ...

-- What one and several actions from a source are called. Those from an action bar go by the name of the bar.
local NOUNS = {
	CLASS = { "class ability", "class abilities" },
	TRADE = { "trade skill", "trade skills" },
	CONSUMABLES = { "consumable", "consumables" },
	COMMANDS = { "command", "commands" },
	PET = { "pet command", "pet commands" },
}

local function GetNoun(fill, source, count)
	local bar = fill.bars[source]
	if bar then
		return "from " .. (bar.isForm and "your form or stance bar" or bar.name)
	end
	return NOUNS[source][count == 1 and 1 or 2]
end

-- Only the first row with consumables gets any, so what is missing from the bags explains nothing about the others.
local function IsFirstWithConsumables(group)
	for _, other in ipairs(ns.GROUPS) do
		if GamepadAutoBarsDB.sources[other.id] == "CONSUMABLES" then
			return other == group
		end
	end
end

-- Returns the text for a group after a fill, such as "2 consumables · 2 empty slots", and the reason if it is known.
function ns.GetStatus(fill, group)
	local db = GamepadAutoBarsDB
	local source, fallback = db.sources[group.id], db.fallbacks[group.id]
	local counts, empty, refused, loading = {}, 0, 0, #group.positions
	for _, cell in ipairs(fill.cells) do
		if cell.group == group then
			-- An action that WoW took but does not show yet is an item that is still loading.
			local isLoading = cell.action.kind and cell.isAllowed and not cell.actual.kind
			loading = loading - (isLoading and 0 or 1)
			if not cell.action.kind then
				empty = empty + 1
			elseif not cell.isAllowed then
				refused = refused + 1
			elseif not isLoading then
				counts[cell.from] = (counts[cell.from] or 0) + 1
			end
		end
	end
	local parts = {}
	local function Add(count, text)
		if count > 0 then
			table.insert(parts, count .. " " .. text)
		end
	end
	for _, from in ipairs(source == fallback and { source } or { source, fallback }) do
		if counts[from] then
			Add(counts[from], GetNoun(fill, from, counts[from]))
		end
	end
	Add(empty, empty == 1 and "empty slot" or "empty slots")
	Add(refused, "not allowed by WoW")
	Add(loading, "still loading")
	local isShort = loading == 0 and (counts.CONSUMABLES or 0) + refused < #group.positions
	return table.concat(parts, " · "), isShort and IsFirstWithConsumables(group) and fill.missing or nil
end
