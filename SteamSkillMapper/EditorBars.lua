-- Shows the action bars behind the gamepad bars while WoW's gamepad bar editor is open. WoW hides its own then. The
-- pictures follow each change as it is made. Moving one moves the action on its bar. They cannot be used.
local _, ns = ...

local ICON_SIZE, GAP, LABEL_WIDTH, PADDING = 32, 4, 140, 12
local ROW_HEIGHT = ICON_SIZE + GAP
local EMPTY_ICON = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"

local panel
local rows = {}

local function ReleaseKey()
	if not InCombatLockdown() then
		ClearOverrideBindings(panel)
	end
end

-- The right pad's press selects what is under the pointer, which needs a click here.
local function TakeKey(button)
	if not InCombatLockdown() then
		SetOverrideBindingClick(panel, true, ns.SELECT_KEY, button:GetName())
	end
end

local function Move(button)
	ns.MoveAction(button.slot, button.from)
end

local function CreateButton(row, position)
	local button = CreateFrame("Button", ("SteamSkillMapperPicture%d_%d"):format(row, position), panel)
	button:SetSize(ICON_SIZE, ICON_SIZE)
	button:RegisterForDrag("LeftButton")
	button:SetScript("OnDragStart", Move)
	button:SetScript("OnReceiveDrag", Move)
	button:SetScript("OnClick", Move)
	button:SetScript("OnEnter", TakeKey)
	button:SetScript("OnLeave", ReleaseKey)
	return button
end

local function CreateRow(index)
	local row = { icons = {}, buttons = {} }
	local top = -PADDING - (index - 1) * ROW_HEIGHT
	row.label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	row.label:SetPoint("LEFT", panel, "TOPLEFT", PADDING, top - ICON_SIZE / 2)
	for position = 1, ns.BUTTONS_PER_BAR do
		local icon = panel:CreateTexture(nil, "ARTWORK")
		icon:SetSize(ICON_SIZE, ICON_SIZE)
		icon:SetPoint("TOPLEFT", PADDING + LABEL_WIDTH + (position - 1) * (ICON_SIZE + GAP), top)
		row.icons[position] = icon
		row.buttons[position] = CreateButton(index, position)
		row.buttons[position]:SetPoint("CENTER", icon)
	end
	return row
end

-- Dims the actions that no gamepad button shows, such as those that the Skip options leave out.
local function UpdateRow(row, bar)
	row.label:SetText(bar.name)
	for position, icon in ipairs(row.icons) do
		local button = bar.preview[bar.first + position - 1]
		local texture = button.from and C_ActionBar.GetActionTexture(button.from)
		row.buttons[position].slot, row.buttons[position].from = bar.first + position - 1, button.from
		icon:SetTexture(texture or EMPTY_ICON)
		icon:SetDesaturated(texture ~= nil and not button.isShown)
		icon:SetAlpha(button.isShown and 1 or 0.4)
	end
end

function ns.UpdatePictures()
	if not GamepadActionBarEditFrame:IsShown() then
		return
	end
	local bars = ns.GetFilledBars()
	for index, bar in ipairs(bars) do
		rows[index] = rows[index] or CreateRow(index)
		UpdateRow(rows[index], bar)
	end
	for index, row in ipairs(rows) do
		row.label:SetShown(index <= #bars)
		for position, icon in ipairs(row.icons) do
			icon:SetShown(index <= #bars)
			row.buttons[position]:SetShown(index <= #bars)
		end
	end
	panel:SetHeight(2 * PADDING + #bars * ROW_HEIGHT - GAP)
	panel:SetShown(#bars > 0)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then
		ReleaseKey() -- WoW allows it until this event ends.
		return
	elseif event == "ACTIONBAR_SLOT_CHANGED" then
		ns.UpdatePictures()
		return
	end
	-- The editor is its parent, so both close together.
	panel = CreateFrame("Frame", nil, GamepadActionBarEditFrame)
	panel:SetPoint("TOP", UIParent, "TOP", 0, -20)
	panel:SetWidth(2 * PADDING + LABEL_WIDTH + ns.BUTTONS_PER_BAR * (ICON_SIZE + GAP) - GAP)
	local background = panel:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints()
	background:SetColorTexture(0, 0, 0, 0.6)
	GamepadActionBarEditFrame:HookScript("OnShow", ns.UpdatePictures)
	panel:SetScript("OnHide", ReleaseKey)
	frame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
	frame:RegisterEvent("PLAYER_REGEN_DISABLED")
end)
