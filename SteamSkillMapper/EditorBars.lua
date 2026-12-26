-- Shows the action bars behind the gamepad bars while WoW's gamepad bar editor is open. WoW hides its own then. These
-- are pictures only: they cannot be clicked or used.
local _, ns = ...

local ICON_SIZE, GAP, LABEL_WIDTH, PADDING = 32, 4, 140, 12
local ROW_HEIGHT = ICON_SIZE + GAP
local EMPTY_ICON = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"

local panel
local rows = {}

local function CreateRow(index)
	local row = { icons = {} }
	local top = -PADDING - (index - 1) * ROW_HEIGHT
	row.label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	row.label:SetPoint("LEFT", panel, "TOPLEFT", PADDING, top - ICON_SIZE / 2)
	for position = 1, ns.BUTTONS_PER_BAR do
		local icon = panel:CreateTexture(nil, "ARTWORK")
		icon:SetSize(ICON_SIZE, ICON_SIZE)
		icon:SetPoint("TOPLEFT", PADDING + LABEL_WIDTH + (position - 1) * (ICON_SIZE + GAP), top)
		row.icons[position] = icon
	end
	return row
end

-- Dims the actions that no gamepad button shows, such as those that the Skip options leave out.
local function UpdateRow(row, bar)
	row.label:SetText(bar.name)
	local isShown = {}
	for _, action in ipairs(bar.actions) do
		isShown[action.slot] = action.shown
	end
	for position, icon in ipairs(row.icons) do
		local slot = bar.first + position - 1
		local texture = C_ActionBar.GetActionTexture(slot)
		icon:SetTexture(texture or EMPTY_ICON)
		icon:SetDesaturated(texture ~= nil and not isShown[slot])
		icon:SetAlpha(isShown[slot] and 1 or 0.4)
	end
end

local function Update()
	local bars = ns.GetFilledBars()
	for index, bar in ipairs(bars) do
		rows[index] = rows[index] or CreateRow(index)
		UpdateRow(rows[index], bar)
	end
	for index, row in ipairs(rows) do
		row.label:SetShown(index <= #bars)
		for _, icon in ipairs(row.icons) do
			icon:SetShown(index <= #bars)
		end
	end
	panel:SetHeight(2 * PADDING + #bars * ROW_HEIGHT - GAP)
	panel:SetShown(#bars > 0)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	-- The editor is its parent, so both close together.
	panel = CreateFrame("Frame", nil, GamepadActionBarEditFrame)
	panel:SetPoint("TOP", UIParent, "TOP", 0, -20)
	panel:SetWidth(2 * PADDING + LABEL_WIDTH + ns.BUTTONS_PER_BAR * (ICON_SIZE + GAP) - GAP)
	local background = panel:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints()
	background:SetColorTexture(0, 0, 0, 0.6)
	GamepadActionBarEditFrame:HookScript("OnShow", Update)
end)
