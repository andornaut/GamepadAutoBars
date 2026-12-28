-- Carries changes made in WoW's gamepad bar editor over to the normal bars. Only their order counts: the gamepad bars
-- are filled again afterwards, which closes any gap.
local _, ns = ...

-- Whether a gamepad button holds something other than what the last fill left there.
function ns.HasChanged(cell)
	return not ns.IsSame(ns.Read(cell.slot), cell.actual)
end

-- If the normal bar changed too, since the last fill, then the comparison means nothing.
local function IsBarUntouched(bar)
	for slot, action in pairs(bar.before) do
		if not ns.IsSame(ns.Read(slot), action) then
			return false
		end
	end
	return true
end

-- Returns the new order of a bar's actions, those that left it and the number that joined it.
-- An action that joined has the gamepad slot to take it from. One that stayed has the slot where it is now.
local function GetNewOrder(bar, cells, others)
	local order, kept, removed, added = {}, {}, {}, 0
	-- A spell on the bar can also be a class ability. Match moves within the bar before filtering other sources.
	local moved = {}
	for _, cell in ipairs(cells) do
		if cell.bar == bar and cell.action.slot and ns.HasChanged(cell) then
			table.insert(moved, cell.action)
		end
	end
	for _, cell in ipairs(cells) do
		if cell.bar == bar then
			local action = ns.HasChanged(cell) and ns.Read(cell.slot) or cell.action
			local isOther = not action.slot and cell.isMixed and ns.Find(others, action) and not ns.Find(moved, action)
			if action.kind and not isOther then
				table.insert(order, action.slot and action or { from = cell.slot, action = action })
				kept[action] = true
			end
		end
	end
	for _, action in ipairs(bar.actions) do
		if action.shown and not action.hidden and not kept[action] then
			table.insert(removed, action)
		end
	end
	for index, entry in ipairs(order) do
		if entry.from then
			local match = ns.Find(removed, entry.action)
			if match then
				order[index] = table.remove(removed, match)
			else
				added = added + 1
			end
		end
	end
	for _, action in ipairs(bar.actions) do
		if not action.shown then
			table.insert(order, action)
		end
	end
	return order, removed, added
end

-- Reuse occupied slots before adding empty ones. Return nil if the bar has too few slots.
local function GetTargets(bar, removed, added)
	local slots, dropped, last = {}, {}, 0
	for index = 1, #removed - added do
		dropped[removed[index].slot] = true
	end
	for _, action in ipairs(bar.actions) do
		if not action.hidden and not dropped[action.slot] then
			table.insert(slots, action.slot)
			last = action.slot
		end
	end
	local empty = {}
	for slot, action in pairs(bar.before) do
		if not action.kind then
			table.insert(empty, slot)
		end
	end
	-- The nearest slot after the last action, else the nearest before it.
	table.sort(empty, function(a, b)
		if (a > last) ~= (b > last) then
			return a > last
		end
		return math.abs(a - last) < math.abs(b - last)
	end)
	for index = 1, added - #removed do
		if not empty[index] then
			return nil
		end
		table.insert(slots, empty[index])
	end
	table.sort(slots)
	return slots, dropped
end

-- Uses the cursor, which can carry every kind of action. Returns with the cursor empty.
local function Move(from, to, isSwap)
	ClearCursor()
	PickupAction(from)
	PlaceAction(to)
	if isSwap and GetCursorInfo() then
		PlaceAction(from)
	end
	ClearCursor()
end

local function Apply(plan)
	local at = {}
	for _, entry in ipairs(plan.order) do
		if entry.slot then
			at[entry.slot] = entry
		end
	end
	for index, entry in ipairs(plan.order) do
		local from, to = entry.slot, plan.targets[index]
		if from and from ~= to then
			Move(from, to, true)
			local displaced = at[to]
			at[from], at[to] = displaced, entry
			entry.slot = to
			if displaced then
				displaced.slot = from
			end
		end
	end
	for index, entry in ipairs(plan.order) do
		if entry.from then
			Move(entry.from, plan.targets[index])
		end
	end
	for slot in pairs(plan.dropped) do
		ns.Write(slot, {})
	end
end

-- Returns the bars of all fills that the editor changed, each with its fill.
local function GetChangedBars(fills)
	local changed = {}
	for _, fill in ipairs(fills) do
		local seen = {}
		for _, cell in ipairs(fill.cells) do
			if cell.bar and not seen[cell.bar] and ns.HasChanged(cell) then
				seen[cell.bar] = true
				table.insert(changed, { fill = fill, bar = cell.bar })
			end
		end
	end
	return changed
end

-- Compares the gamepad bars with the last fills. Returns what to change on each normal bar, or nothing and a message if
-- the edit cannot be kept. A form or stance has a fill of its own, and an action can move from one fill to the other.
local function GetPlans(fills)
	local plans, lost, seen = {}, {}, {}
	for _, change in ipairs(GetChangedBars(fills)) do
		local fill, bar = change.fill, change.bar
		if seen[bar.first] or not IsBarUntouched(bar) then
			return {}, bar.name .. " changed in more than one way at once."
		end
		seen[bar.first] = true
		local order, removed, added = GetNewOrder(bar, fill.cells, fill.others)
		local targets, dropped = GetTargets(bar, removed, added)
		if not targets then
			return {}, bar.name .. " is full, so take an action off it first."
		end
		table.insert(plans, { fill = fill, bar = bar, order = order, targets = targets, dropped = dropped })
		for _, action in ipairs(removed) do
			table.insert(lost, action)
		end
	end
	-- Only bars keep an order, so an action dropped on another source would vanish.
	for _, fill in ipairs(fills) do
		for _, cell in ipairs(fill.cells) do
			local action = ns.HasChanged(cell) and ns.Read(cell.slot)
			if action and ns.Find(lost, action) and (not cell.bar or cell.isMixed and ns.Find(fill.others, action)) then
				return {}, "An action can only move between buttons that show an action bar."
			end
		end
	end
	return plans
end

-- Reorders the normal bars to match the gamepad bars. Returns a message if the edit cannot be kept. The next fill then
-- undoes it.
function ns.ApplyEdits(fills)
	local plans, problem = GetPlans(fills)
	for _, plan in ipairs(plans) do
		Apply(plan)
	end
	return problem
end

-- Returns, for each bar of the fills, what its slots will hold once the edit is applied: the slot that has the action
-- now, and whether a gamepad button will show it.
function ns.PreviewEdits(fills)
	local previews = {}
	for _, fill in ipairs(fills) do
		for _, bar in pairs(fill.bars) do
			local preview = {}
			for slot in pairs(bar.before) do
				preview[slot] = { from = slot }
			end
			for _, action in ipairs(bar.actions) do
				preview[action.slot].isShown = action.shown
			end
			previews[bar] = preview
		end
	end
	for _, plan in ipairs((GetPlans(fills))) do
		local preview, room = previews[plan.bar], 0
		for _, cell in ipairs(plan.fill.cells) do
			if cell.bar == plan.bar and not cell.isFixed then
				room = room + 1
			end
		end
		for slot in pairs(plan.dropped) do
			preview[slot] = {}
		end
		for index, entry in ipairs(plan.order) do
			preview[plan.targets[index]] = { from = entry.slot or entry.from, isShown = index <= room }
		end
	end
	return previews
end
