-- Draws the options page and its dropdowns. WoW's own dropdowns are not used: in gamepad mode, highlighting or opening
-- one that an add-on made switches WoW's gamepad bindings, and WoW then blocks its own later actions.
local _, ns = ...

local LABEL_X, CONTROL_X, CONTROL_WIDTH = 37, 270, 230
-- Two dropdowns in one row
local HALF_WIDTH, SECOND_X = 160, 445
local EDIT_WIDTH = CONTROL_X - LABEL_X - 20
local ROW_HEIGHT, HEADING_HEIGHT, LINE_HEIGHT = 30, 45, 40
-- The extra space between a row and what follows it. It shows which text and rows belong together.
local HEADING_GAP, TEXT_GAP, COLUMN_GAP = 14, 24, 10
local LIST_ROW_HEIGHT, LIST_PADDING = 22, 8
local EDIT_TEXT = "Edit the gamepad bars"
local RESET_TEXT, CONFIRM_TEXT = "Reset to defaults", "Press again to reset"

local page = CreateFrame("Frame")
page:Hide() -- WoW shows it. A frame that is already shown would miss OnShow the first time.
ns.page = page
local scroll = CreateFrame("ScrollFrame", nil, page, "ScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 0, -4)
scroll:SetPoint("BOTTOMRIGHT", -22, 4)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(SECOND_X + HALF_WIDTH + 20, 1)
scroll:SetScrollChild(content)

local controls, items = {}, {}
local section, height = nil, 0
local isAfterRow = false

local function IsGamepadMode()
	return C_InputInterfaceStyle.GetCurrentStyle() == Enum.InputDeviceInterfaceType.Gamepad
end

-- WoW lets add-ons direct its gamepad cursor through SmartNavigation, but not in combat.
local function CanMoveCursor()
	return IsGamepadMode() and not InCombatLockdown()
end

-- Puts the cursor left of the control. It moves up and down between controls that line up.
local function AnchorCursor(control)
	SmartNavigation_SetCustomCursorAnchorPointForFrame(control, CreateAnchor("RIGHT", control, "LEFT", -7, 0))
end

local list = CreateFrame("Frame", nil, page)
list:Hide()
list:SetFrameStrata("DIALOG")
list:SetClampedToScreen(true)
list:EnableMouse(true)
local listBackground = list:CreateTexture(nil, "BACKGROUND")
listBackground:SetAtlas("common-dropdown-c-bg")
listBackground:SetPoint("TOPLEFT", -17, 12)
listBackground:SetPoint("BOTTOMRIGHT", 17, -22)

local function CloseList()
	if not list:IsShown() then
		return
	end
	-- Before hiding the list, so that the cursor goes straight back to the dropdown.
	if CanMoveCursor() and page:IsVisible() then
		SmartNavigation:HandlePanelOpen(SettingsPanel)
	end
	list:Hide()
end

-- WoW calls this when B is pressed in the list.
function list.SmartNavigationCloseHandler()
	CloseList()
	return true
end

local function AddItem()
	local item = CreateFrame("Button", nil, list)
	item:SetPoint("TOPLEFT", 4, -LIST_PADDING - #items * LIST_ROW_HEIGHT)
	item:SetPoint("RIGHT", -4, 0)
	item:SetHeight(LIST_ROW_HEIGHT)
	item:SetNormalFontObject("GameFontHighlight")
	item:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
	item:SetScript("OnClick", function(self)
		local dropdown, value = list.dropdown, self.value
		dropdown.Choose(value) -- Before the cursor returns to the dropdown and shows its hint.
		CloseList()
		dropdown.onChange()
	end)
	table.insert(items, item)
end

local function OpenList(dropdown)
	if list:IsShown() and list.dropdown == dropdown then
		CloseList()
		return
	end
	if IsGamepadMode() and InCombatLockdown() then
		ns.Say("you can open this list after combat.")
		return
	end
	list.dropdown = dropdown
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", dropdown, "BOTTOMLEFT", 0, -2)
	list:SetWidth(dropdown:GetWidth())
	list:SetHeight(#dropdown.choices * LIST_ROW_HEIGHT + 2 * LIST_PADDING)
	local value = dropdown.GetValue()
	local current = items[1]
	for index, item in ipairs(items) do
		local choice = dropdown.choices[index]
		item:SetShown(choice ~= nil)
		if choice then
			local isCurrent = choice[1] == value
			item.value = choice[1]
			item:SetNormalFontObject(isCurrent and "GameFontNormal" or "GameFontHighlight")
			item:SetText(choice[2])
			current = isCurrent and item or current
		end
	end
	GameTooltip:Hide()
	list:Show()
	if CanMoveCursor() then
		SmartNavigation:HandlePanelOpen(list)
		SmartNavigation:SetTargetButtonForFrame(list, current)
	end
end

local function ShowTooltip(control)
	GameTooltip:SetOwner(control, "ANCHOR_RIGHT", control.tooltipX or 0, 0)
	GameTooltip:SetText(control.title, 1, 1, 1)
	if control.getStatus then
		local status, reason = control.getStatus()
		for _, line in ipairs({ status, reason }) do
			GameTooltip:AddLine(line, 1, 1, 1, true)
		end
	end
	GameTooltip:AddLine(control.tooltip, nil, nil, nil, true)
	GameTooltip:Show()
end

-- Shows the new status of the row under the cursor.
function ns.UpdateTooltip()
	for _, control in ipairs(controls) do
		if control.getStatus and GameTooltip:IsShown() and GameTooltip:IsOwned(control) then
			ShowTooltip(control)
		end
	end
end

local function RegisterControl(control, title, tooltip)
	control.title, control.tooltip = title, tooltip
	control:SetScript("OnEnter", ShowTooltip)
	control:SetScript("OnLeave", function() GameTooltip:Hide() end)
	table.insert(controls, control)
end

-- Puts a control in the row that starts at the given height.
local function PlaceControl(control, x, top, title, tooltip)
	control:SetPoint("LEFT", content, "TOPLEFT", x, -top - ROW_HEIGHT / 2)
	RegisterControl(control, title, tooltip)
end

local function AddControl(control, title, tooltip)
	PlaceControl(control, CONTROL_X, height, title, tooltip)
	height, isAfterRow = height + ROW_HEIGHT, true
	content:SetHeight(height + 16)
end

local function AddGap(gap)
	height, isAfterRow = height + (isAfterRow and gap or 0), false
end

local function AddRow(control, name, tooltip, isUsable)
	local label = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	label:SetPoint("LEFT", content, "TOPLEFT", LABEL_X, -height - ROW_HEIGHT / 2)
	label:SetText(name)
	control.label, control.isUsable = label, isUsable
	AddControl(control, section .. ": " .. name, tooltip)
end

-- Greys out the rows that do nothing now.
function ns.UpdateRows()
	for _, control in ipairs(controls) do
		if control.isUsable then
			local isUsable = control.isUsable()
			control:SetEnabled(isUsable)
			control:SetAlpha(isUsable and 1 or 0.5)
			if control.label then
				control.label:SetFontObject(isUsable and "GameFontNormal" or "GameFontDisable")
			end
		end
	end
end

function ns.AddHeading(text)
	AddGap(HEADING_GAP)
	local heading = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
	heading:SetPoint("TOPLEFT", 7, -height - 16)
	heading:SetText(text)
	section = text
	height = height + HEADING_HEIGHT
end

-- A paragraph about the rows below it.
function ns.AddText(text)
	AddGap(TEXT_GAP)
	local paragraph = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	paragraph:SetPoint("TOPLEFT", LABEL_X, -height)
	paragraph:SetWidth(CONTROL_X + CONTROL_WIDTH - LABEL_X)
	paragraph:SetJustifyH("LEFT")
	paragraph:SetSpacing(3)
	paragraph:SetText(text)
	height = height + paragraph:GetStringHeight() + 10
end

-- The row is greyed out while isUsable, if given, returns false. The same goes for ns.AddDropdown.
function ns.AddCheckbox(name, db, key, default, onChange, tooltip, isUsable)
	local checkbox = CreateFrame("CheckButton", nil, content, "SettingsCheckboxTemplate")
	checkbox.onChange = onChange
	function checkbox.Reset()
		db[key] = default
		checkbox:SetChecked(default)
	end
	checkbox:SetScript("OnClick", function(self)
		db[key] = self:GetChecked() and true or false
		onChange()
	end)
	checkbox:SetChecked(db[key])
	AddRow(checkbox, name, tooltip, isUsable)
end

-- By label, with None and Leave as it is last.
local LAST = { NONE = 1, MANUAL = 2 }
local function Sort(choices)
	local sorted = { unpack(choices) }
	table.sort(sorted, function(a, b)
		local lastA, lastB = LAST[a[1]] or 0, LAST[b[1]] or 0
		if lastA ~= lastB then
			return lastA < lastB
		end
		return a[2] < b[2]
	end)
	return sorted
end

-- Each choice is a saved value and its label.
local function CreateDropdown(width, choices, db, key, default, onChange)
	local dropdown = CreateFrame("Button", nil, content)
	dropdown.choices, dropdown.onChange = Sort(choices), onChange
	dropdown:SetSize(width, 25)
	local background = dropdown:CreateTexture(nil, "BACKGROUND")
	background:SetAtlas("common-dropdown-c-button")
	background:SetPoint("TOPLEFT", -7, 7)
	background:SetPoint("BOTTOMRIGHT", 7, -7)
	dropdown:SetNormalFontObject("GameFontNormal")
	dropdown:SetHighlightFontObject("GameFontHighlight")
	local arrow = dropdown:CreateTexture(nil, "OVERLAY")
	arrow:SetAtlas("common-dropdown-c-button-hover-arrow", true)
	arrow:SetPoint("BOTTOM", 0, -5)
	function dropdown.GetValue() return db[key] end
	function dropdown.Choose(value)
		db[key] = value
		local text = choices[1][2]
		for _, choice in ipairs(choices) do
			text = choice[1] == value and choice[2] or text
		end
		dropdown:SetText(text)
	end
	function dropdown.Reset() dropdown.Choose(default) end
	dropdown:SetScript("OnClick", OpenList)
	dropdown.Choose(db[key])
	while #items < #choices do
		AddItem()
	end
	return dropdown
end

function ns.AddDropdown(name, choices, db, key, default, onChange, tooltip, isUsable)
	AddRow(CreateDropdown(CONTROL_WIDTH, choices, db, key, default, onChange), name, tooltip, isUsable)
end

-- Names the columns above rows of two dropdowns.
function ns.AddColumnNames(...)
	AddGap(COLUMN_GAP)
	for index, x in ipairs({ CONTROL_X, SECOND_X }) do
		local text = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		text:SetPoint("BOTTOM", content, "TOPLEFT", x + HALF_WIDTH / 2, -height - 16)
		text:SetText((select(index, ...)))
	end
	height = height + 20
end

-- A row of two dropdowns. Each comes as a table with its choices, db, default, tooltip and isUsable, and both have the
-- same key in their db. Their tooltips show the row's status, right of both so that they cover neither.
function ns.AddDropdownPair(name, key, onChange, getStatus, first, second)
	local top = height
	local function Create(half)
		local dropdown = CreateDropdown(HALF_WIDTH, half.choices, half.db, key, half.default, onChange)
		dropdown.getStatus = getStatus
		return dropdown
	end
	local left = Create(first)
	left.tooltipX = SECOND_X - CONTROL_X
	AddRow(left, name, first.tooltip, first.isUsable)
	local dropdown = Create(second)
	dropdown.isUsable = second.isUsable
	PlaceControl(dropdown, SECOND_X, top, section .. ": " .. name .. ", then", second.tooltip)
end

local function ResetAll()
	CloseList()
	local isChanged = {}
	for _, control in ipairs(controls) do
		if control.onChange then
			control.Reset()
			isChanged[control.onChange] = true
		end
	end
	for onChange in pairs(isChanged) do
		onChange()
	end
end

-- Opens WoW's gamepad bar editor. WoW would block the editor's actions if the add-on's own code opened it, so the
-- button is one of WoW's secure ones. Those also protect the window they are in, so it leaves the page during combat.
local function AddEditButton(tooltip)
	local button = CreateFrame("Button", nil, content, "SecureActionButtonTemplate, UIPanelButtonTemplate")
	button:SetSize(EDIT_WIDTH, 25)
	button:SetText(EDIT_TEXT)
	button:SetAttribute("type", "click")
	button:SetAttribute("clickbutton", GamepadActionBarEditFrameEnterEditMode)
	button:SetAttribute("useOnKeyDown", false)
	button:RegisterForClicks("AnyUp")
	button:SetEnabled(IsGamepadMode()) -- WoW reloads the interface when the mode changes
	button:SetMotionScriptsWhileDisabled(true)
	button:SetScript("PreClick", function() HideUIPanel(SettingsPanel) end)
	RegisterControl(button, EDIT_TEXT, tooltip)
	local top = -height - ROW_HEIGHT / 2
	local function Attach()
		button:SetParent(content)
		button:SetPoint("LEFT", content, "TOPLEFT", LABEL_X, top)
		button:Show()
	end
	Attach()
	button:RegisterEvent("PLAYER_REGEN_DISABLED")
	button:RegisterEvent("PLAYER_REGEN_ENABLED")
	button:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			Attach()
		elseif not InCombatLockdown() then
			button:Hide()
			button:ClearAllPoints()
			button:SetParent(UIParent)
		end
	end)
end

-- The first press asks for a second one, because WoW's own confirmation switches the gamepad bindings.
local function AddResetButton(tooltip)
	local button = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
	button:SetSize(CONTROL_WIDTH, 25)
	button:SetText(RESET_TEXT)
	button.isAsking = false
	button:SetScript("OnClick", function(self)
		self.isAsking = not self.isAsking
		self:SetText(self.isAsking and CONFIRM_TEXT or RESET_TEXT)
		if not self.isAsking then
			ResetAll()
		end
	end)
	AddControl(button, RESET_TEXT, tooltip)
	button:SetScript("OnLeave", function(self)
		self.isAsking = false
		self:SetText(RESET_TEXT)
		GameTooltip:Hide()
	end)
end

-- Below a line, because these belong to no section.
function ns.AddButtons(editTooltip, resetTooltip)
	local line = content:CreateTexture(nil, "ARTWORK")
	line:SetAtlas("Options_HorizontalDivider", true)
	line:SetPoint("TOPLEFT", 7, -height - LINE_HEIGHT / 2)
	line:SetWidth(CONTROL_X + CONTROL_WIDTH - 7)
	height = height + LINE_HEIGHT
	AddEditButton(editTooltip)
	AddResetButton(resetTooltip)
end

-- WoW calls this when it resets all of its options.
page.OnDefault = ResetAll

local isAnchored = false
page:SetScript("OnShow", function()
	if not CanMoveCursor() then
		return
	end
	if not isAnchored then
		isAnchored = true
		SmartNavigation_MarkFrameIgnored(scroll.ScrollBar)
		for _, group in ipairs({ controls, items }) do
			for _, control in ipairs(group) do
				AnchorCursor(control)
			end
		end
	end
	-- WoW looked for buttons before it put this page in its window.
	SmartNavigation:UpdateParent(page)
end)
page:SetScript("OnHide", function() list:Hide() end)

-- On entering the page, WoW selects a row of its own that is hidden.
hooksecurefunc(SettingsPanel, "FocusContainer", function()
	if page:IsVisible() and CanMoveCursor() then
		local button = SmartNavigation:GetCurrentButton()
		if not button or not button:IsVisible() then
			SmartNavigation:SelectTopLeftButton()
		end
	end
end)

page:RegisterEvent("PLAYER_REGEN_DISABLED")
page:RegisterEvent("GLOBAL_MOUSE_DOWN")
page:SetScript("OnEvent", function(_, event)
	local isInside = event == "GLOBAL_MOUSE_DOWN" and list:IsShown()
		and (list:IsMouseOver() or list.dropdown:IsMouseOver())
	if not isInside then
		CloseList()
	end
end)
