# Gamepad Auto Bars

Gamepad Auto Bars is an add-on for World of Warcraft: Forever that fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables. It also supports mapping actions to the back buttons of the Steam Controller (2026).

## With any controller

- Fills the gamepad bars from your action bars, in order and without gaps
- Finds your trade skills and class abilities such as totems, forms, stances and auras
- Picks the best potions, bandages, food and drink in your bags
- Lets you choose what goes on each group of four buttons
- Shows your action bars while WoW's gamepad bar editor is open. If you move an action in the editor, it moves on your action bar too

Install the add-on and turn on Gamepad (Alpha) mode in WoW's options. Hold RT, LT or both to see your actions. Enter `/gab` to open the options.

Only consumables with English descriptions work. If you play in another language, some or all consumables may be missing from your gamepad bars.

## With the 2026 Steam Controller

- Use the right pad to move the mouse pointer and the left pad to zoom. Tap or press either pad once to select what you're pointing at or twice to use it
- Choose what happens when you press the back buttons (L4, L5, R4 and R5) or hold View or Menu

These controls are optional and stay off until you set up the Steam layout:

1. Open `World of Warcraft/_forever_/Interface/AddOns/GamepadAutoBars/SteamLayout`
2. Copy `controller_neptune_wow_forever.vdf` into Steam's templates folder:
   - Windows: `C:\Program Files (x86)\Steam\controller_base\templates\`
   - Linux: `~/.local/share/Steam/controller_base/templates/`
   - Linux Flatpak: `~/.var/app/com.valvesoftware.Steam/.local/share/Steam/controller_base/templates/`
3. Restart Steam
4. Choose the "WoW Forever" template. If you start WoW from Steam, choose it in WoW's controller settings in Steam. If you start WoW from Battle.net, choose it in Settings, Controller, Desktop Layout
5. In WoW, enter `/gab` and tick "Enable Steam layout"

Press R4 to check that the map opens. If it doesn't, choose the template again.

On Linux, Proton can make WoW see the same controller twice. WoW then sees every button past the layout. If holding View shows "No interface frame to focus", start WoW with these environment variables:

```text
SDL_GAMECONTROLLER_IGNORE_DEVICES=0x28de/0x1302,0x28de/0x1303,0x28de/0x1304
PROTON_DISABLE_HIDRAW=0x28DE/0x1302,0x28DE/0x1303,0x28DE/0x1304
```

If you turn on the controller or start Steam after WoW starts, WoW may ignore the controller. If only the pads work, start WoW with this variable too:

```text
SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=1
```

If an update changes the Steam layout, the changelog will say so. Copy the file again when that happens.

This add-on is not affiliated with Blizzard Entertainment or Valve.

The [source and the full guide](https://github.com/andornaut/GamepadAutoBars) are on GitHub, where you can also report problems.
