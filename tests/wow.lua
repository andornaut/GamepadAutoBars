-- A stand-in for the parts of WoW's API that the addon uses. new() returns a fresh game.
local GAMEPAD_SLOT = 181 -- WoW stores the gamepad's actions after those of every other bar.
local STANCE_SLOT = 401

local function noop() end

-- An object that accepts any method call.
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
		table.insert(widget.regions, text)
		return text
	end
	function widget.HookScript(self, name, handler) rawset(self, name, handler) end
	function widget.IsShown(self) return rawget(self, "shown") or false end
	return setmetatable(widget, { __index = function() return noop end })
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
			table.remove(timers, 1)()
		end
	end

	-- Logs in and lets the addon settle.
	function game.login()
		local ns = {}
		for _, file in ipairs({ "Consumables", "Skills", "Commands", "ActionBars", "Edits", "EditorBars", "Buttons",
			"Options" }) do
			assert(loadfile("SteamSkillMapper/" .. file .. ".lua"))("SteamSkillMapper", ns)
		end
		game.fire("PLAYER_LOGIN")
		game.fire("PLAYER_ENTERING_WORLD")
		game.runTimers()
		return ns
	end

	-- Presses the button that an option shows until it shows the label.
	function game.choose(option, label)
		local row = game.options[option]
		local first = row.text
		row.show()
		repeat
			row.onClick(row.Button)
			assert(row.text == label or row.text ~= first, option .. " does not offer " .. label)
		until row.text == label
		game.runTimers()
	end

	-- Fires an event of WoW's own interface code.
	function game.trigger(event, ...)
		for _, callback in ipairs(game.callbacks[event] or {}) do
			callback("owner", ...)
		end
		game.runTimers()
	end

	-- Ticks or unticks a checkbox.
	function game.tick(option, value)
		game.checkboxes[option]:SetValue(value)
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

-- WoW's own A, X, Y and B buttons without a trigger.
local function CreateOnScreenButtons()
	local onScreen = {}
	for index = 1, 4 do
		local button = Widget()
		button.SpecialActionIcon = {
			SetAtlas = function(_, atlas) button.icon = atlas end,
			SetTexture = function(_, texture) button.icon = texture end,
		}
		button.OnClick = "WoW's own"
		onScreen["ActionButton" .. index] = button
	end
	return onScreen
end

-- Frames, timers, WoW's settings and its modes.
local function GetInterface(game, frames, timers, editor)
	return {
		print = function(text) table.insert(game.printed, text) end,
		CreateFrame = function(_, name, parent)
			local frame = Widget()
			if parent == editor then
				game.editorBars = frame
			end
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
		UnitExists = function() return false end,
		UIParent = Widget(),
		GamepadActionBarEditFrame = editor,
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
		GamepadMainActionBarFrame = { PageUnit = { actionBars = { topBar = { Right = game.onScreen } } } },
		C_InputInterfaceStyle = { GetCurrentStyle = function() return tonumber(game.cvars.InputDeviceInterfaceStyle) end },
		C_CVar = {
			GetCVar = function(name) return game.cvars[name] end,
			SetCVar = function(name, value) game.cvars[name] = value end,
		},
		C_Timer = { After = function(_, callback) table.insert(timers, callback) end },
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
		CreateMacro = function(name, _, text)
			assert(not game.inCombat, "a macro was created in combat")
			table.insert(game.macros, { name = name, text = text })
		end,
		UnitClass = function() return "", game.class end,
		Constants = { MacroConsts = { MAX_ACCOUNT_MACROS = 120 } },
		ClearOverrideBindings = function() game.bindings = {} end,
		SetOverrideBinding = function(_, _, key, command)
			assert(not game.inCombat, "a binding changed in combat")
			game.bindings[key] = command
		end,
		SetOverrideBindingSpell = function(_, _, key, spell) game.bindings[key] = "SPELL " .. spell end,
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

-- WoW's options window.
local function GetOptions(game)
	return {
		CreateSettingsListSectionHeaderInitializer = function(name)
			game.heading = name
			return {}
		end,
		CreateSettingsButtonInitializer = function(name, text, onClick, _, addSearchTags)
			assert(addSearchTags ~= nil, "WoW requires this argument")
			local row = { text = text }
			row.Button = {
				SetText = function(_, value) row.text = value end,
				RegisterForClicks = function(_, ...) row.clicks = table.concat({ ... }, " ") end,
			}
			local initializer = {
				data = { buttonText = text },
				InitFrame = function(_, shown) shown.onClick = onClick end,
				Resetter = function(_, hidden) hidden.onClick = nil end,
			}
			function row.GetElementData() return initializer end
			function row.show() initializer:InitFrame(row) end
			function row.hide() initializer:Resetter(row) end
			-- Sections share the names of some rows.
			local isShared = name:find(" choice$") or ("Top Right Bottom Left"):find(name, 1, true)
			name = isShared and game.heading .. ", " .. name or name
			assert(not game.options[name], "two options are named " .. name)
			game.options[name] = row
			return initializer
		end,
		SettingsPanel = {
			GetSettingsList = function()
				return { ScrollBox = { ForEachFrame = function(_, callback)
					callback({ GetElementData = function() return {} end }) -- A heading has no button
					for _, row in pairs(game.options) do
						callback(row)
					end
				end } }
			end,
		},
		CONTROLS_LABEL = "Controls",
		EventRegistry = {
			RegisterCallback = function(_, event, callback)
				game.callbacks[event] = game.callbacks[event] or {}
				table.insert(game.callbacks[event], callback)
			end,
		},
		Settings = {
			RegisterVerticalLayoutCategory = function()
				return { GetID = function() return 7 end }, { AddInitializer = function(_, initializer) assert(initializer) end }
			end,
			RegisterAddOnSetting = function(_, variable, key, db, kind, name, default)
				assert(type(db[key]) == kind and type(default) == kind, name)
				assert(not game.onChange[variable], "two settings share " .. variable)
				local setting = { name = name, default = default, SetValue = function(_, value)
					db[key] = value
					game.onChange[variable]()
				end }
				return setting
			end,
			SetOnValueChangedCallback = function(variable, callback) game.onChange[variable] = callback end,
			CreateCheckbox = function(_, setting) game.checkboxes[setting.name] = setting end,
			VarType = { Boolean = "boolean" },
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
			RequestLoadSpellData = noop,
			GetSpellDescription = function(id) return game.items[id][2] end,
			GetSpellName = function(id)
				for _, spell in pairs(game.book) do
					if spell.spellID == id then
						return spell.name
					end
				end
				return "Spell " .. id
			end,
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
		macros = { { name = "Heal" } }, class = "SHAMAN",
		actions = {}, bags = {}, items = {}, unloadedItems = {},
		spells = {}, forms = {}, professions = {}, book = {}, mounts = {},
		cvars = { GamepadStanceBarOverride = "1", interactOnLeftClick = "1", InputDeviceInterfaceStyle = "1" },
		level = 14, writes = 0, printed = {}, bindings = {}, callbacks = {}, options = {}, checkboxes = {}, onChange = {},
		inCombat = false, hasTotems = false, stanceBar = nil,
	}
	local frames, timers = {}, {}
	local editor = Widget()
	game.onScreen = CreateOnScreenButtons()
	AddControls(game, frames, timers, editor)
	for _, globals in ipairs({
		GetInterface(game, frames, timers, editor), GetBars(game), GetOptions(game), GetItems(game), GetSpells(game),
	}) do
		for name, value in pairs(globals) do
			_G[name] = value
		end
	end
	SteamSkillMapperDB, SteamSkillMapperCharDB = nil, nil
	return game
end

return wow
