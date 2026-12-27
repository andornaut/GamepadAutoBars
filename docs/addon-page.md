# Gamepad Auto Bars

Gamepad Auto Bars fills World of Warcraft Forever's own gamepad bars automatically, from your normal action bars, your class abilities and your bags. It works with any controller. An optional part adds the pads and back buttons of the 2026 Steam Controller.

## With any controller

- Fills the gamepad bars from your action bars, in order and without gaps
- Finds class abilities such as totems, forms, stances and auras, your trade skills, and the best potions, bandages, food and drink in your bags
- Lets you choose what each group of four buttons shows
- Shows your action bars while WoW's gamepad bar editor is open. Move an action there, and it moves on your action bar too

Install the addon, turn on Gamepad (Alpha) mode in WoW's options, and hold RT, LT or both to see your actions. Enter `/gab` to open the options.

Consumables are recognized by their English descriptions, so they are missing or incomplete in other languages.

## With the 2026 Steam Controller

- Right pad: mouse. Left pad: zoom. On both, one tap or press selects and two use
- L4, R4, R5, L5, and holding View or Menu: choose what they do

This part is off until you set it up, because it needs a layout in Steam:

1. Open `World of Warcraft/_forever_/Interface/AddOns/GamepadAutoBars/SteamLayout`
2. Copy `controller_neptune_wow_forever.vdf` into Steam's templates folder:
   - Windows: `C:\Program Files (x86)\Steam\controller_base\templates\`
   - Linux: `~/.local/share/Steam/controller_base/templates/`
   - Linux Flatpak: `~/.var/app/com.valvesoftware.Steam/.local/share/Steam/controller_base/templates/`
3. Restart Steam
4. Choose the "WoW Forever" template. If you start WoW from Steam, choose it in that game's controller settings. If you start WoW from Battle.net, choose it in Settings, Controller, Desktop Layout
5. In WoW, enter `/gab` and tick "Enable Steam layout"

To check it, press R4: the map opens. If it does not, choose the template again.

On Linux, Proton can show WoW the controller twice, and WoW then sees every button past the layout. If holding View shows "No interface frame to focus", start WoW with these environment variables:

```text
SDL_GAMECONTROLLER_IGNORE_DEVICES=0x28de/0x1302,0x28de/0x1303,0x28de/0x1304
PROTON_DISABLE_HIDRAW=0x28DE/0x1302,0x28DE/0x1303,0x28DE/0x1304
```

WoW can also ignore the controller if you turn it on, or start Steam, after WoW has started. If only the pads work then, start WoW with this variable too:

```text
SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=1
```

When an update changes the layout, its changelog says so. Copy the file again then.

This addon is not affiliated with Blizzard Entertainment or Valve.

The [source and the full guide](https://github.com/andornaut/GamepadAutoBars) are on GitHub, where you can also report problems.
