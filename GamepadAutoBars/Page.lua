-- Draws the options page and its dropdowns. WoW's own dropdowns are not used: in gamepad mode, highlighting or opening
-- one that an addon made switches WoW's gamepad bindings, and WoW then blocks its own later actions.
local _, ns = ...

local LABEL_X, CONTROL_X, CONTROL_WIDTH = 37, 270, 230
local ROW_HEIGHT, HEADING_HEIGHT = 30, 45
local LIST_ROW_HEIGHT, LIST_PADDING = 22, 8
local RESET_TEXT, CONFIRM_TEXT = "Reset to defaults", "Press again to reset"

local page = CreateFrame("Frame")
page:Hide() -- WoW shows it. A frame that is already shown would miss OnShow the first time.
ns.page = page
local scroll = CreateFrame("ScrollFrame", nil, page, "ScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 0, -4)
scroll:SetPoint("BOTTOMRIGHT", -22, 4)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(CONTROL_X + CONTROL_WIDTH + 20, 1)
scroll:SetScrollChild(content)

local controls, items, links = {}, {}, {}
local section, height = nil, 0

-- WoW lets addons direct its gamepad cursor through SmartNavigation, but not in combat.
local function CanMoveCursor()
	return ns.IsGamepadMode() and not InCombatLockdown()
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
list:SetWidth(CONTROL_WIDTH)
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
	item:SetSize(CONTROL_WIDTH - 8, LIST_ROW_HEIGHT)
	item:SetNormalFontObject("GameFontHighlight")
	item:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
	item:SetScript("OnClick", function(self)
		local dropdown, value = list.dropdown, self.value
		CloseList()
		dropdown.Choose(value)
		dropdown.onChange()
	end)
	table.insert(items, item)
end

local function OpenList(dropdown)
	if list:IsShown() and list.dropdown == dropdown then
		CloseList()
		return
	end
	if ns.IsGamepadMode() and InCombatLockdown() then
		ns.Say("the options cannot change in combat. Try again when it ends.")
		return
	end
	list.dropdown = dropdown
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", dropdown, "BOTTOMLEFT", 0, -2)
	list:SetHeight(#dropdown.choices * LIST_ROW_HEIGHT + 2 * LIST_PADDING)
	local current = items[1]
	for index, item in ipairs(items) do
		local choice = dropdown.choices[index]
		item:SetShown(choice ~= nil)
		if choice then
			local isCurrent = choice[1] == dropdown.GetValue()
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
	GameTooltip:SetOwner(control, "ANCHOR_RIGHT")
	GameTooltip:SetText(control.title, 1, 1, 1)
	GameTooltip:AddLine(control.tooltip, nil, nil, nil, true)
	GameTooltip:Show()
end

local function AddRow(control, name, tooltip, isUsable)
	local label = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	label:SetPoint("LEFT", content, "TOPLEFT", LABEL_X, -height - ROW_HEIGHT / 2)
	label:SetText(name)
	control:SetPoint("LEFT", content, "TOPLEFT", CONTROL_X, -height - ROW_HEIGHT / 2)
	control.title, control.tooltip = section .. ": " .. name, tooltip
	control.label, control.isUsable = label, isUsable
	control:SetScript("OnEnter", ShowTooltip)
	control:SetScript("OnLeave", function() GameTooltip:Hide() end)
	table.insert(controls, control)
	height = height + ROW_HEIGHT
	content:SetHeight(height + 10)
end

-- Greys out the rows that do nothing now.
function ns.UpdateRows()
	for _, control in ipairs(controls) do
		if control.isUsable then
			local isUsable = control.isUsable()
			control:SetEnabled(isUsable)
			control:SetAlpha(isUsable and 1 or 0.5)
			control.label:SetFontObject(isUsable and "GameFontNormal" or "GameFontDisable")
		end
	end
end

function ns.AddHeading(text)
	local heading = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
	heading:SetPoint("TOPLEFT", 7, -height - 16)
	heading:SetText(text)
	section = text
	height = height + HEADING_HEIGHT
end

-- A paragraph below a heading.
function ns.AddText(text)
	local paragraph = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	paragraph:SetPoint("TOPLEFT", LABEL_X, -height)
	paragraph:SetWidth(CONTROL_X + CONTROL_WIDTH - LABEL_X)
	paragraph:SetJustifyH("LEFT")
	paragraph:SetSpacing(3)
	paragraph:SetText(text)
	height = height + paragraph:GetStringHeight() + 10
end

-- WoW does not let addons open a link, so this is a box to copy it from.
function ns.AddLink(name, url, tooltip)
	local box = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
	box:SetSize(CONTROL_WIDTH - 8, 25)
	box:SetAutoFocus(false)
	local function Restore(self)
		self:SetText(url)
		self:SetCursorPosition(0)
	end
	Restore(box)
	box:SetScript("OnTextChanged", function(self, isTyped)
		if isTyped then
			Restore(self)
			self:HighlightText()
		end
	end)
	box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
	box:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	AddRow(box, name, tooltip)
	table.remove(controls) -- Copying needs a keyboard, so the gamepad cursor skips the box.
	table.insert(links, box)
end

function ns.AddCheckbox(name, db, key, default, onChange, tooltip)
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
	AddRow(checkbox, name, tooltip)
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

-- Each choice is a saved value and its label. The row is greyed out while isUsable, if given, returns false.
function ns.AddDropdown(name, choices, db, key, default, onChange, tooltip, isUsable)
	local dropdown = CreateFrame("Button", nil, content)
	dropdown.choices, dropdown.onChange = Sort(choices), onChange
	dropdown:SetSize(CONTROL_WIDTH, 25)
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
	AddRow(dropdown, name, tooltip, isUsable)
end

local function ResetAll()
	CloseList()
	local isChanged = {}
	for _, control in ipairs(controls) do
		if control.Reset then
			control.Reset()
			isChanged[control.onChange] = true
		end
	end
	for onChange in pairs(isChanged) do
		onChange()
	end
end

-- The first press asks for a second one, because WoW's own confirmation switches the gamepad bindings.
function ns.AddResetButton(name, tooltip)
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
	AddRow(button, name, tooltip)
	button:SetScript("OnLeave", function(self)
		self.isAsking = false
		self:SetText(RESET_TEXT)
		GameTooltip:Hide()
	end)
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
		for _, link in ipairs(links) do
			SmartNavigation_MarkFrameIgnored(link)
		end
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
