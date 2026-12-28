-- A stand-in for the parts of WoW's API that the add-on uses. new() returns a fresh game.
local GAMEPAD_SLOT = 181 -- WoW stores the gamepad's actions after those of every other bar.
local STANCE_SLOT = 401

local function noop() end

-- An object that accepts any method call. WoW's methods start with a capital, unlike the add-on's own fields.
local function Widget()
	local widget = { regions = {} }
	function widget.SetScript(self, name, handler) rawset(self, name, handler) end
	function widget.GetScript(self, name) return rawget(self, name) end
	function widget.CreateTexture()
		local texture = Widget()
		function texture.SetTexture(self, value) rawset(self, "texture", value) end
		function texture.SetAlpha(self, value) rawset(self, "alpha", value) end
		function texture.SetShown(self, value) rawset(self, "shown", value) end
		table.insert(widget.regions, texture)
		return texture
	end
	function widget.CreateFontString()
		local text = Widget()
		function text.SetText(self, value) rawset(self, "text", value) end
		function text.GetStringHeight() return 12 end
		table.insert(widget.regions, text)
		return text
	end
	function widget.HookScript(self, name, handler) rawset(self, name, handler) end
	function widget.SetText(self, value) rawset(self, "text", value) end
	function widget.SetEnabled(self, value) rawset(self, "enabled", value) end
	function widget.SetChecked(self, value) rawset(self, "checked", value) end
	function widget.GetChecked(self) return rawget(self, "checked") end
	function widget.SetAttribute(self, name, value) rawset(self, "attribute-" .. name, value) end
	function widget.SetParent(self, value) rawset(self, "parent", value) end
	function widget.IsShown(self) return rawget(self, "shown") or false end
	function widget.IsVisible(self)
		local parent = rawget(self, "parent")
		return self:IsShown() and (not parent or parent:IsVisible())
	end
	function widget.SetShown(self, value)
		local wasShown = self:IsShown()
		rawset(self, "shown", value)
		local handler = rawget(self, value and "OnShow" or "OnHide")
		if handler and value ~= wasShown then
			handler(self)
		end
	end
	function widget.Show(self) self:SetShown(true) end
	function widget.Hide(self) self:SetShown(false) end
	return setmetatable(widget, { __index = function(_, name) return name:find("^%u") and noop or nil end })
end

-- Adds what a test does to the game: events, options and the gamepad bar editor.
local function AddControls(game, frames, timers, editor)
	function game.fire(event, ...)
		for _, frame in ipairs(frames) do
			if frame.events[event] and frame.OnEvent then
				frame:OnEvent(event, ...)
			end
		end
	end

	function game.runTimers()
		local count = 0
		while timers[1] do
			count = count + 1
			assert(count < 50, "timers never settle")
			local first = 1
			for index, timer in ipairs(timers) do
				first = timer.time < timers[first].time and index or first
			end
			local timer = table.remove(timers, first)
			game.time = timer.time
			timer.callback()
		end
	end

	-- Whether any frame has a text that contains this one.
	function game.hasText(part)
		for _, widget in ipairs(frames) do
			for _, region in ipairs(widget.regions) do
				if type(rawget(region, "text")) == "string" and region.text:find(part, 1, true) then
					return true
				end
			end
		end
		return false
	end

	-- Logs in and lets the add-on settle.
	function game.login()
		local ns = {}
		for line in io.lines("GamepadAutoBars/GamepadAutoBars.toc") do
			if line:find("%.lua$") then
				assert(loadfile("GamepadAutoBars/" .. line))("GamepadAutoBars", ns)
			end
		end
		game.fire("PLAYER_LOGIN")
		game.fire("PLAYER_ENTERING_WORLD")
		game.runTimers()
		return ns
	end

	-- Finds an option by its name, with its section if others share the name.
	function game.option(name)
		local found
		for _, frame in ipairs(frames) do
			local title = rawget(frame, "title")
			if title and (title == name or title:sub(-#name - 2) == ": " .. name) then
				assert(not found, "two options are named " .. name)
				found = frame
			end
		end
		return assert(found, "no option is named " .. name)
	end

	-- Every option with a list of choices.
	function game.dropdowns()
		local dropdowns = {}
		for _, frame in ipairs(frames) do
			if rawget(frame, "choices") then
				table.insert(dropdowns, frame)
			end
		end
		return dropdowns
	end

	-- The choices in the open list, by their text.
	function game.listed()
		local listed = {}
		for _, frame in ipairs(frames) do
			if rawget(frame, "value") and frame:IsVisible() then
				listed[frame.text] = frame
			end
		end
		return listed
	end

	function game.choose(name, label)
		local dropdown = game.option(name)
		game.page:Show()
		dropdown:OnClick()
		local item = assert(game.listed()[label], name .. " does not offer " .. label)
		item:OnClick()
		assert(dropdown.text == label, name .. " shows " .. dropdown.text)
		game.runTimers()
	end

	-- Ticks or unticks a checkbox.
	function game.tick(name, value)
		local checkbox = game.option(name)
		checkbox:SetChecked(value)
		checkbox:OnClick()
		game.runTimers()
	end

	-- Opens WoW's gamepad bar editor, makes changes and closes it.
	function game.edit(change)
		editor.shown = true
		editor.OnShow(editor)
		change()
		game.fire("BAG_UPDATE_DELAYED")
		game.runTimers()
		editor.shown, game.mayEditBars = false, true
		editor.OnHide(editor)
		game.runTimers()
		game.mayEditBars = false
	end
end

-- Frames, timers, WoW's settings and its modes.
local function GetInterface(game, frames, timers, editor)
	return {
		print = function(text) table.insert(game.printed, text) end,
		CreateFrame = function(_, name, parent)
			local frame = Widget()
			if parent == editor and not name then
				game.editorBars = frame
			end
			frame.parent, frame.shown = parent, true
			frame.events = {}
			frame.RegisterEvent = function(_, event) frame.events[event] = true end
			frame.GetName = function() return name end
			table.insert(frames, frame)
			if name then
				game[name] = frame
			end
			return frame
		end,
		hooksecurefunc = function(object, name, hook)
			local original = object[name]
			object[name] = function(...)
				original(...)
				hook(...)
			end
		end,
		InCombatLockdown = function() return game.inCombat end,
		UnitLevel = function() return game.level end,
		GetLocale = function() return game.locale end,
		UIParent = Widget(),
		GamepadActionBarEditFrame = editor,
		GamepadActionBarEditFrameEnterEditMode = Widget(),
		HideUIPanel = noop,
		SlashCmdList = {},
		NUM_BAG_SLOTS = 0,
		Enum = {
			GamepadStanceBarOverride = { Page1RightBar = 3 },
			InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 },
			ItemClass = { Consumable = 0 },
			ItemConsumableSubclass = { Potion = 1, Bandage = 7 },
			SpellBookItemType = { Flyout = 4 },
			SpellBookSpellBank = { Player = 0 },
		},
		C_InputInterfaceStyle = { GetCurrentStyle = function() return tonumber(game.cvars.InputDeviceInterfaceStyle) end },
		C_CVar = {
			GetCVar = function(name) return game.cvars[name] end,
			SetCVar = function(name, value) game.cvars[name] = value end,
		},
		C_Timer = { After = function(seconds, callback)
			table.insert(timers, { time = game.time + seconds, callback = callback })
		end },
	}
end

-- Action bars, the cursor and key bindings.
local function GetBars(game)
	local function Edit(slot)
		assert(not game.inCombat, "an action bar changed in combat")
		assert(slot >= GAMEPAD_SLOT or game.mayEditBars, "a normal action bar changed")
		game.writes = game.writes + 1
	end
	return {
		GetActionInfo = function(slot)
			local action = game.actions[slot]
			if action then
				-- A macro's id is the spell that it would cast now.
				return action[1], action[1] == "macro" and math.random(1e6) or action[2], action[1] == "spell" and "spell" or nil
			end
		end,
		GetActionText = function(slot) return game.actions[slot][2] end,
		GetCursorInfo = function() return game.cursor and game.cursor[1] end,
		ClearCursor = function() game.cursor = nil end,
		PlaceAction = function(slot)
			Edit(slot)
			game.cursor, game.actions[slot] = game.actions[slot], assert(game.cursor)
		end,
		PickupAction = function(slot)
			Edit(slot)
			game.cursor, game.actions[slot] = game.actions[slot], nil
		end,
		PickupMacro = function(index)
			local macro = game.macros[index]
			game.cursor = macro and { "macro", macro.name }
		end,
		GetMacroIndexByName = function(name)
			for index, macro in ipairs(game.macros) do
				if macro.name == name then
					return index
				end
			end
			return 0
		end,
		GetNumMacros = function() return #game.macros, 0 end,
		CreateMacro = function(name, icon, text)
			assert(not game.inCombat, "a macro was created in combat")
			table.insert(game.macros, { name = name, icon = icon, text = text })
		end,
		EditMacro = function(index, _, icon, text)
			assert(not game.inCombat, "a macro changed in combat")
			game.macros[index].icon, game.macros[index].text = icon, text
		end,
		GetMacroInfo = function(name)
			for _, macro in ipairs(game.macros) do
				if macro.name == name then
					return name, macro.icon, macro.text .. "\n"
				end
			end
		end,
		strtrim = function(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end,
		-- Pictures of add-ons have numbers below zero, and none before WoW restarts.
		GetFileIDFromPath = function(path)
			if game.fileIDs[path] == nil then
				game.fileCount = game.fileCount + 1
				game.fileIDs[path] = path:find("AddOns") and -game.fileCount or 1000 + game.fileCount
			end
			return game.fileIDs[path] or nil
		end,
		UnitClass = function() return "", game.class end,
		Constants = { MacroConsts = { MAX_ACCOUNT_MACROS = 120 } },
		ClearOverrideBindings = function() game.bindings = {} end,
		SetOverrideBinding = function(_, _, key, command)
			assert(not game.inCombat, "a binding changed in combat")
			game.bindings[key] = command
		end,
		SetOverrideBindingSpell = function(_, _, key, spell) game.bindings[key] = "SPELL " .. spell end,
		SetOverrideBindingMacro = function(_, _, key, macro) game.bindings[key] = "MACRO " .. macro end,
		SetOverrideBindingClick = function(_, _, key, button) game.bindings[key] = "CLICK " .. button end,
		GamepadActionBarBindingUtil = {
			-- Units 5 to 8 are the letters without a trigger, which WoW reserves and does not store.
			GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(_, unit)
				assert(unit <= 4 or unit >= 9, "a reserved gamepad button")
				return GAMEPAD_SLOT - 1 + (unit <= 4 and unit or unit - 4)
			end,
		},
		C_ActionBar = {
			GetActionTexture = function(slot) return game.actions[slot] and "icon " .. game.actions[slot][2] end,
			HasBonusActionBar = function() return game.stanceBar ~= nil end,
			GetBonusBarIndex = function() return game.stanceBar end,
		},
		C_GamepadUI = { GetFirstGamepadActionBarStorageSlotIndexForActiveStance = function() return STANCE_SLOT end },
	}
end

-- WoW's options window and its gamepad cursor.
local function GetOptions(game)
	local function AssertMayMove()
		assert(game.cvars.InputDeviceInterfaceStyle == "1", "the gamepad cursor moved without gamepad mode")
		assert(not game.inCombat, "the gamepad cursor moved in combat")
	end
	local window = Widget()
	return {
		GameTooltip = Widget(),
		SettingsPanel = window,
		CreateAnchor = function(...) return { ... } end,
		SmartNavigation = {
			HandlePanelOpen = function(_, frame)
				AssertMayMove()
				game.cursorIn = frame == window and "window" or "list"
			end,
			SetTargetButtonForFrame = function(_, _, button)
				AssertMayMove()
				game.cursorOn = button
			end,
			UpdateParent = AssertMayMove,
			GetCurrentButton = function() return game.cursorOn end,
			SelectTopLeftButton = function()
				AssertMayMove()
				game.cursorOn = "first option"
			end,
		},
		SmartNavigation_MarkFrameIgnored = AssertMayMove,
		SmartNavigation_SetCustomCursorAnchorPointForFrame = AssertMayMove,
		Settings = {
			RegisterCanvasLayoutCategory = function(page)
				game.page = page
				return { GetID = function() return 7 end }
			end,
			RegisterAddOnCategory = noop,
			OpenToCategory = function(id) game.opened = id end,
		},
	}
end

-- Bags and items.
local function GetItems(game)
	return {
		C_Container = {
			GetContainerNumSlots = function() return 20 end,
			GetContainerItemID = function(_, slot) return game.bags[slot] end,
		},
		-- game.items[id] = { subclass, spell description, minimum level }
		C_Item = {
			GetItemInfoInstant = function(id)
				if game.items[id] then
					return id, "", "", "", 1, 0, game.items[id][1]
				end
			end,
			GetItemSpell = function(id)
				if game.items[id] then
					return "spell", id
				end
			end,
			GetItemInfo = function(id) return "name", "link", 1, 1, game.items[id][3] end,
			IsUsableItem = function() return true end,
			RequestLoadItemDataByID = function(id) game.items[id] = game.items[id] or game.unloadedItems[id] end,
			PickupItem = function(id) game.cursor = game.items[id] and { "item", id } end,
		},
	}
end

-- Class abilities, professions, the spell book and mounts.
local function GetSpells(game)
	return {
		HasMultiCastActionBar = function() return game.hasTotems end,
		GetNumShapeshiftForms = function() return #game.forms end,
		GetShapeshiftFormInfo = function(index) return "icon", false, true, game.forms[index] end,
		GetProfessions = function() return unpack(game.professions, 1, 6) end,
		GetProfessionInfo = function(index)
			local lines = { { "Cooking", 1, 10 }, { "Fishing", 2, 20 } }
			local name, count, offset = unpack(lines[index])
			return name, "icon", 1, 75, count, offset
		end,
		IsMounted = function() return false end,
		C_Spell = {
			PickupSpell = function(id) game.cursor = { "spell", id } end,
			RequestLoadSpellData = function(id) game.unloadedSpells[id] = nil end,
			GetSpellDescription = function(id) return game.unloadedSpells[id] and "" or game.items[id][2] end,
			GetSpellName = function(id)
				for _, spell in pairs(game.book) do
					if spell.spellID == id then
						return spell.name
					end
				end
				return "Spell " .. id
			end,
			-- game.unusable[id] is "power" when only mana is missing.
			IsSpellUsable = function(id) return not game.unusable[id], game.unusable[id] == "power" end,
			GetSpellInfo = function(id) return { castTime = 0, maxRange = game.spells[id] and game.spells[id].range or 0 } end,
		},
		C_SpellBook = {
			IsSpellKnown = function(id) return game.travelSpell == id end,
			GetSpellBookItemInfo = function(index) return game.book[index] end,
			GetNumSpellBookSkillLines = function() return 1 end,
			GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 3 } end,
			GetSpellBookItemType = function(index)
				if index == 2 then
					return 4, 262
				end
				return 1, index
			end,
			PickupSpellBookItem = function() game.cursor = { "flyout", 262 } end,
		},
		C_MountJournal = {
			GetMountIDs = function() return game.mounts end,
			GetMountInfoByID = function() return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, true end,
			GetMountUsabilityByID = function() return game.level >= 40 end,
			SummonByID = function() game.mounted = true end,
		},
	}
end

local wow = { GAMEPAD_SLOT = GAMEPAD_SLOT, STANCE_SLOT = STANCE_SLOT }

function wow.new()
	local game = {
		macros = { { name = "Heal" } }, class = "SHAMAN", fileIDs = {}, fileCount = 0,
		actions = {}, bags = {}, items = {}, unloadedItems = {}, unloadedSpells = {},
		spells = {}, unusable = {}, forms = {}, professions = {}, book = {}, mounts = {},
		cvars = { GamepadStanceBarOverride = "1", InputDeviceInterfaceStyle = "1" },
		level = 14, locale = "enUS", time = 0, writes = 0, printed = {}, bindings = {},
		inCombat = false, hasTotems = false, stanceBar = nil,
	}
	local frames, timers = {}, {}
	local editor = Widget()
	game.editor = editor
	AddControls(game, frames, timers, editor)
	for _, globals in ipairs({
		GetInterface(game, frames, timers, editor), GetBars(game), GetOptions(game), GetItems(game), GetSpells(game),
	}) do
		for name, value in pairs(globals) do
			_G[name] = value
		end
	end
	GamepadAutoBarsDB, GamepadAutoBarsCharDB, GamepadAutoBars_OpenOptions = nil, nil, nil
	return game
end

return wow
