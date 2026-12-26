# Steam Skill Mapper

Steam Skill Mapper fills World of Warcraft Forever's own gamepad bars from your normal action bars, and adds the pads and back buttons of the 2026 Steam Controller.

**This addon has two parts.** CurseForge installs the addon. You copy the Steam layout yourself, once, as described below. Without it the gamepad bars are filled, but the pads, the back buttons, A and Y do not work as described.

## Features

- Fills the gamepad bars from your action bars, in order and without gaps
- Finds class abilities such as totems, forms, stances and auras, your trade skills, and the best potions, bandages, food and drink in your bags
- Lets you choose what each group of four buttons shows
- Makes the right pad a mouse: one tap or press selects, two use
- Lets you choose what A, Y and the back buttons do
- Shows your action bars while WoW's gamepad bar editor is open. Move an action there, and it moves on your action bar too

Consumables are recognized by their English descriptions, so they are missing or incomplete in other languages.

## Set up the Steam layout

You need Steam and a 2026 Steam Controller.

1. Open `World of Warcraft/_forever_/Interface/AddOns/SteamSkillMapper/SteamLayout`
2. Copy `controller_neptune_wow_forever.vdf` into Steam's templates folder:
   - Windows: `C:\Program Files (x86)\Steam\controller_base\templates\`
   - Linux: `~/.local/share/Steam/controller_base/templates/`
   - Linux Flatpak: `~/.var/app/com.valvesoftware.Steam/.local/share/Steam/controller_base/templates/`
3. Restart Steam
4. Choose the "WoW Forever" template. If you start WoW from Steam, choose it in that game's controller settings. If you start WoW from Battle.net, choose it in Settings, Controller, Desktop Layout
5. In WoW, turn on Gamepad (Alpha) mode in the options

To check it, press R4: the map opens. If it does not, choose the template again.

When an update changes the layout, its changelog says so. Copy the file again then.

## Use

- RT, LT, or both, with A, X, Y, B or the D-pad: your actions
- R4: map. R5: bags. L4: Escape. L5: a random favorite mount, else a travel form
- Hold View: switch between gamepad mode and mouse and keyboard mode

Enter `/ssm` to open the options.

This addon is not affiliated with Blizzard Entertainment or Valve.

The [source and the full guide](https://github.com/andornaut/SteamSkillMapper) are on GitHub, where you can also report problems.
