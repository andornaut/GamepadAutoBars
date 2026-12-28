std = "lua51"
max_line_length = 120

files["GamepadAutoBars"] = {
	globals = { "SLASH_GAMEPADAUTOBARS1", "SlashCmdList", "GamepadAutoBarsCharDB", "GamepadAutoBarsDB",
		"GamepadAutoBars_OpenOptions" },
	read_globals = {
		"Constants", "C_ActionBar", "C_CVar", "C_Container", "C_GamepadUI", "C_InputInterfaceStyle", "C_Item", "C_Spell", "C_SpellBook",
		"C_Timer", "ClearCursor", "CreateFrame", "CreateMacro", "EditMacro",
		"CreateAnchor", "Enum", "GameTooltip", "GamepadActionBarBindingUtil",
		"GamepadActionBarEditFrame", "GamepadActionBarEditFrameEnterEditMode", "GetActionInfo", "GetActionText", "GetCursorInfo", "GetFileIDFromPath", "GetLocale",
		"GetMacroIndexByName", "GetMacroInfo", "GetNumMacros", "GetNumShapeshiftForms", "GetProfessionInfo", "GetProfessions", "GetShapeshiftFormInfo",
		"HasMultiCastActionBar", "HideUIPanel", "InCombatLockdown", "NUM_BAG_SLOTS", "PickupAction",
		"PickupMacro", "PlaceAction", "strtrim",
		"Settings", "SettingsPanel", "SmartNavigation", "SmartNavigation_MarkFrameIgnored",
		"SmartNavigation_SetCustomCursorAnchorPointForFrame", "UIParent", "UnitClass", "UnitLevel", "hooksecurefunc",
	},
}
files["tests"] = {
	globals = { "GamepadAutoBarsCharDB", "GamepadAutoBarsDB", "GamepadAutoBars_OpenOptions" },
	read_globals = { "C_Timer", "GamepadActionBarEditFrameEnterEditMode", "GetMacroInfo", "SettingsPanel", "SlashCmdList" },
}
