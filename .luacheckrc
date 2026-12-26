std = "lua51"
max_line_length = 120

files["SteamSkillMapper"] = {
	globals = { "SLASH_STEAMSKILLMAPPER1", "SlashCmdList", "SteamSkillMapperCharDB", "SteamSkillMapperDB",
		"SteamSkillMapper_OpenOptions" },
	read_globals = {
		"CONTROLS_LABEL", "Constants", "C_ActionBar", "C_CVar", "C_Container", "C_GamepadUI", "C_InputInterfaceStyle", "C_Item", "C_MountJournal", "C_Spell", "C_SpellBook",
		"C_Timer", "ClearCursor", "ClearOverrideBindings", "CreateFrame", "CreateMacro", "EditMacro",
		"CreateAnchor", "Dismount", "Enum", "EventRegistry", "GameTooltip", "GamepadActionBarBindingUtil",
		"GamepadActionBarEditFrame", "GamepadMainActionBarFrame", "GetActionInfo", "GetActionText", "GetCursorInfo", "GetFileIDFromPath",
		"GetMacroIndexByName", "GetMacroInfo", "GetNumMacros", "GetNumShapeshiftForms", "GetProfessionInfo", "GetProfessions", "GetShapeshiftFormInfo",
		"HasMultiCastActionBar", "InCombatLockdown", "IsMounted", "NUM_BAG_SLOTS", "PickupAction",
		"PickupMacro", "PlaceAction", "SetOverrideBinding", "SetOverrideBindingClick", "SetOverrideBindingSpell", "strtrim",
		"Settings", "SettingsPanel", "SmartNavigation", "SmartNavigation_MarkFrameIgnored",
		"SmartNavigation_SetCustomCursorAnchorPointForFrame", "UIParent", "UnitClass", "UnitExists", "UnitLevel", "hooksecurefunc",
	},
}
files["tests"] = {
	globals = { "SteamSkillMapperCharDB", "SteamSkillMapperDB" },
	read_globals = { "GetMacroInfo", "SettingsPanel", "SlashCmdList", "SteamSkillMapper_OpenOptions" },
}
