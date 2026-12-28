# Gamepad Auto Bars

[![Test](https://github.com/andornaut/GamepadAutoBars/actions/workflows/test.yml/badge.svg?branch=main&event=push)](https://github.com/andornaut/GamepadAutoBars/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/license/MIT)

Gamepad Auto Bars is an add-on for World of Warcraft: Forever that fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables. It also supports mapping actions to the back buttons of the Steam Controller (2026).

[![Gamepad bars filled by Gamepad Auto Bars](./screenshots/bars.png)](./screenshots/bars.png)

## Features

With any controller:

- Fills WoW's own [gamepad bars](#gamepad-bars) from your action bars, in order and without gaps
- Shows [class abilities](#sources) like totems, forms, stances and auras without taking up space on an action bar
- Shows your [trade skills](#sources) and the best [potions, bandages, food and drink](#consumables) in your bags
- Lets you [choose](#configuration) what goes on each group of four buttons
- Moves an action on your action bar when you move it in WoW's [gamepad bar editor](#gamepad-bar-editor). Nothing else changes your action bars

With the 2026 Steam Controller and the included [Steam layout](#steam-controller):

- Use the right pad as a mouse and the left pad to zoom. On either pad, tap or press once to select and twice to use
- Choose what the four back buttons do and what happens when you hold <kbd>View</kbd> or <kbd>Menu</kbd>

## Getting started

You need World of Warcraft: Forever and a controller that works in it.

Copy the [`GamepadAutoBars`](./GamepadAutoBars) folder into WoW's `AddOns` folder:

```bash
git clone https://github.com/andornaut/GamepadAutoBars.git
cp -r GamepadAutoBars/GamepadAutoBars "/path/to/World of Warcraft/_forever_/Interface/AddOns/"
```

Restart WoW, then turn on Gamepad (Alpha) mode in WoW's options. To check that it works, press <kbd>RT</kbd> + <kbd>A</kbd>. It uses the first action on Action Bar 1.

If you have a Steam Controller, also [set up its layout](#set-up-the-steam-layout).

To update, replace the add-on folder and restart WoW.

## Usage

### Gamepad bars

Each row in the options sets the [source](#sources) for four buttons. Here are the defaults:

| Buttons                                                                                | Default source                                                 |
| -------------------------------------------------------------------------------------- | -------------------------------------------------------------- |
| D-pad                                                                                  | Consumables                                                    |
| <kbd>RT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>, then D-pad     | Action Bar 1. A form or stance uses its own action bar instead |
| <kbd>LT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>                 | Action Bar 2                                                   |
| <kbd>LT</kbd> + D-pad                                                                  | Commands                                                       |
| <kbd>LT</kbd> + <kbd>RT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd> | Class abilities, then Action Bar 3                             |
| <kbd>LT</kbd> + <kbd>RT</kbd> + D-pad                                                  | Action Bar 4                                                   |

The add-on fills <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd> in that order. On the D-pad, it goes up, right, down, left. It skips empty buttons on your action bars, so only the order matters.

If two rows have the same choice, the lower row continues where the upper row stops. For "Commands" and "Pet commands", each row shows the same four commands in the same places.

"Fill with" sets the source of a row, and "If empty" sets a second one for any buttons left empty:

- "If empty" defaults to "None" except for <kbd>LT</kbd> + <kbd>RT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>
- The add-on fills all rows from "Fill with" first. "If empty" only uses actions that no row got from "Fill with", so choosing the same source in both columns adds nothing
- An action won't appear on two buttons unless it's on two action bars
- If you set "Fill with" to "Consumables" and run out of potions, the button can show an action from "If empty" instead

### Gamepad bar editor

When "Enable automatic gamepad bars" is on, WoW's gamepad bar editor shows Action Bars 1 to 8 across the top of the screen, even the ones WoW doesn't show. It also shows the action bar for your form or stance. The icons update as you make changes. A dim icon means no gamepad button shows that action.

You can edit your action bars here too, and your gamepad bars update right away:

- To move an action, drag its icon to another button with the mouse, or click the icon and then the other button
- To remove an action, drop it outside the action bars

When you close the editor, your action bars take the order of your gamepad bars:

- An action you move to an empty button goes next to the others, and the gap it left closes
- An action you move to another row goes to that row's action bar
- An action you remove also comes off its action bar

Only rows filled from an action bar keep changes you make on the gamepad bars. The add-on undoes your changes and tells you in chat if you:

- Move an action from an action bar to a row set to "Consumables", "Trade skills" or "Commands"
- Move an action to a full action bar
- Close the editor while you're still moving an action

If you drop an icon on a gamepad button that the add-on fills, it goes back to its action bar, also with a chat message.

## Configuration

Open the options with `/gab` or from the add-on menu by the minimap. The options apply to every character on your account. At the bottom, "Edit the gamepad bars" opens WoW's gamepad bar editor and "Reset to defaults" resets everything on the page.

[![Options](./screenshots/options.png)](./screenshots/options.png)

### Sources

| Source            | Contents                                                                                                                                                  |
| ----------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Action Bar 1 to 8 | The actions on that action bar, even if WoW doesn't show it                                                                                               |
| Class abilities   | The totem you picked in each of WoW's totem menus, or your forms, stances or auras                                                                        |
| Trade skills      | Skills you use in the world, like Fishing, then profession windows. Skills you can't use right now come last, like Fishing without a fishing pole in hand |
| Consumables       | [Potions, bandages, food, drink, scrolls and elixirs](#consumables)                                                                                       |
| Commands          | Commands for targeting, following and attacking, listed below                                                                                             |
| Pet commands      | Attack, Follow, Passive, Stay, Defensive and Assist. Only hunters and warlocks can use them                                                               |
| None              | Empty buttons                                                                                                                                             |
| Leave as it is    | Whatever you put on the buttons in WoW's gamepad bar editor                                                                                               |

| In the options           | On the button  | Effect                                                       |
| ------------------------ | -------------- | ------------------------------------------------------------ |
| Assist (target's target) | Assist         | Selects your target's target                                 |
| Attack target            | Attack         | Attacks your target. Pressing it again won't stop the attack |
| Follow target            | Follow         | Follows the player you've selected                           |
| Set focus                | Set Focus      | Makes your target your focus                                 |
| Target focus             | To Focus       | Selects your focus                                           |
| Target last target       | Last Target    | Selects your last target                                     |
| Target next enemy        | Next Enemy     | Selects the next enemy                                       |
| Target party 1 to 4      | Party 1 to 4   | Selects that party member. WoW doesn't count you             |
| Target previous enemy    | Previous Enemy | Selects the previous enemy                                   |
| Target self              | Self           | Selects you                                                  |

"Top", "Right", "Bottom" and "Left" set the command on each button. "None" leaves it empty.

By default, the buttons show Party 1, Assist, Self and Last Target, in that order. For "Pet commands", they show Follow, Assist, Stay and Attack. Any character can set up pet commands, but only hunters and warlocks see them on their buttons.

Commands and pet commands are general macros, named like Assist and Pet Attack:

- When a row or a Steam Controller button uses a command, the add-on creates the macro if it's missing and keeps it up to date
- If you edit a macro, the add-on leaves it alone
- You can delete a macro once nothing uses it. If it's still in use, it comes back with its original icon and text

"Skip trade skills on bars" and "Skip items on bars" are on by default. Both apply to every row filled from an action bar.

Turn off "Enable automatic gamepad bars" to revert your gamepad bars to how they were before the add-on filled them. Buttons that were empty then are empty again. Rows set to "Leave as it is" don't change.

The gamepad bars can't change in combat, so changes take effect when it ends.

### Consumables

Use "1st choice" through "4th choice" to choose which kinds of items get buttons first. Here are the defaults:

| Choice | Kind                | Contents                                                                                                                      | D-pad                |
| ------ | ------------------- | ----------------------------------------------------------------------------------------------------------------------------- | -------------------- |
| 1st    | Potions             | Best mana potion and best healing potion                                                                                      | Right and left       |
|        |                     | Healthstone                                                                                                                   | Left, or up if taken |
|        |                     | Best item that gives energy or rage, like Thistle Tea. If you have none, an item with a short effect, like a Swiftness Potion | Up, or down if taken |
| 2nd    | Bandages            | Best bandage                                                                                                                  | Left, or up if taken |
| 3rd    | Food and drink      | Best drink and best food                                                                                                      | Down and up          |
| 4th    | Scrolls and elixirs | Items with effects that last for minutes                                                                                      | Any free direction   |

If an item's usual direction is taken, it can go on any free direction. If there aren't enough buttons, mana potions come first, then healing potions, Healthstones and other potions. Drink comes before food.

Choose "None" to skip a choice. The add-on only uses the kinds you choose. Other consumables, like fireworks, never get a button.

The add-on recognizes items by their English descriptions. If you play in another language, some or all of the buttons for "Consumables" may stay empty.

## Steam Controller

Steam Controller support is optional and off by default. You need a 2026 Steam Controller and the WoW Forever layout in Steam. The add-on can't install the layout or check that you're using it. Without it, these options do nothing.

### Set up the Steam layout

1. Copy [`controller_neptune_wow_forever.vdf`](./GamepadAutoBars/SteamLayout/controller_neptune_wow_forever.vdf) into Steam's templates folder, then restart Steam:

   | Platform      | Templates folder                                                                   |
   | ------------- | ---------------------------------------------------------------------------------- |
   | Linux         | `~/.local/share/Steam/controller_base/templates/`                                  |
   | Linux Flatpak | `~/.var/app/com.valvesoftware.Steam/.local/share/Steam/controller_base/templates/` |
   | Windows       | `C:\Program Files (x86)\Steam\controller_base\templates\`                          |

1. Choose the "WoW Forever" template in Steam:

   | How you start WoW                      | Where to choose it                                                |
   | -------------------------------------- | ----------------------------------------------------------------- |
   | From Steam, as a game you added        | That game's controller settings. The layout is active only in WoW |
   | Outside Steam, such as from Battle.net | Settings, Controller, Desktop Layout                              |

1. In WoW, enter `/gab` and tick "Enable Steam layout"

Press <kbd>R4</kbd> to check that the map opens. If it doesn't, choose the layout in Steam again. When an update changes the layout file, copy it again and restart Steam.

On Linux, Proton can show WoW the controller twice, and WoW then sees every button past the layout. If holding View shows "No interface frame to focus", start WoW with these environment variables:

```text
SDL_GAMECONTROLLER_IGNORE_DEVICES=0x28de/0x1302,0x28de/0x1303,0x28de/0x1304
PROTON_DISABLE_HIDRAW=0x28DE/0x1302,0x28DE/0x1303,0x28DE/0x1304
```

WoW can also ignore the controller if you turn it on or start Steam after WoW starts. If only the pads work, start WoW with this variable too:

```text
SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=1
```

### Controls

| Control                                    | Action                                                       |
| ------------------------------------------ | ------------------------------------------------------------ |
| Right pad                                  | Move the mouse. Tap or press once to select and twice to use |
| Left pad                                   | Swipe up or down to zoom. Tap or press as on the right pad   |
| <kbd>L4</kbd>                              | Auto-run                                                     |
| <kbd>L5</kbd>                              | Travel                                                       |
| <kbd>R4</kbd>                              | Map                                                          |
| <kbd>R5</kbd>                              | Bags                                                         |
| Hold <kbd>View</kbd>                       | Switch gamepad mode on or off                                |
| Hold <kbd>Menu</kbd>                       | Edit the gamepad bars                                        |
| All others, and a short press of those two | WoW's usual controls                                         |

You can change the back buttons and the two holds in the options. A hold can switch gamepad mode, open the gamepad bar editor or open the Gamepad Auto Bars options.

Besides auto-run, Travel and WoW's windows, the back buttons can use any command or pet command listed above. That lets you use a trigger's buttons for a normal action bar instead. All of these work even when automatic gamepad bars are off.

Travel picks a random favorite mount if you can ride one. Otherwise, it uses Travel Form or Ghost Wolf. If you have none of these, it does nothing.

Switching gamepad mode takes you from Gamepad (Alpha) mode to WoW's mouse and keyboard mode or back again. You can't switch in combat. When a notice names the new mode, you can let go of the button. WoW reloads its interface each time, which takes a few seconds.

In mouse and keyboard mode, you can rearrange your action bars where you normally see them. Your gamepad bars update to match.

Set the pad controls, haptics, sensitivity and tap timing in Steam. An add-on can't change them. By default, you feel a light click only when you press a pad. A faster swipe moves the pointer farther. The pointer and zoom stop when your finger stops.

With "Enable Steam layout" on in gamepad mode, a left click in the game world only selects, even if WoW's "Interact on Left Click" is on. Only dragging with the right mouse button turns the camera. Clicks work as usual on windows and buttons.

### Keys sent by the layout

| Control                                     | Key                                                                                                  |
| ------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| Either pad, on press                        | <kbd>Ctrl</kbd>+<kbd>F11</kbd>                                                                       |
| <kbd>L4</kbd>                               | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F11</kbd>                                                      |
| <kbd>L5</kbd>, <kbd>R4</kbd>, <kbd>R5</kbd> | <kbd>Shift</kbd>+<kbd>F11</kbd>, <kbd>Ctrl</kbd>+<kbd>F12</kbd>, <kbd>Shift</kbd>+<kbd>F12</kbd>     |
| Hold <kbd>View</kbd>                        | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F12</kbd>, then <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F9</kbd> |
| Hold <kbd>Menu</kbd>                        | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F10</kbd>                                                      |

While "Enable Steam layout" is on, the add-on uses these keys instead of anything you bound to them.

## Developing

Requires Docker and GNU Make.

```bash
make check    # tests and lint, in containers
make test     # Lua tests
make lint     # luacheck, Prettier, markdownlint and shellcheck
make package  # build dist/GamepadAutoBars-<version>.zip (requires zip)
```

`npm install` adds a commit hook that formats the staged files with Prettier.

The [tests](./tests) run the add-on against a [stand-in for WoW's API](./tests/wow.lua). After changing or adding Lua files in the AddOns folder, enter `/reload` in WoW. Restart WoW after adding a new image.

The icon is drawn in [`media/icon.svg`](./media/icon.svg). WoW reads a 64 x 64 TGA version. When WoW shrinks a larger image, it skips pixels, which makes the icon look noisy in the add-on list:

```bash
rsvg-convert -w 1024 media/icon.svg \
  | convert - -resize 64x64 -alpha set -orient TopLeft -depth 8 -compress none GamepadAutoBars/Icon.tga
rsvg-convert -w 400 media/icon.svg -o media/logo.png # For the add-on sites
```

The command icons are drawn in [`media/commands`](./media/commands) and converted the same way into [`GamepadAutoBars/Commands`](./GamepadAutoBars/Commands). Pet commands use the icons from WoW's pet bar.

### Releasing

Set `Version` in [GamepadAutoBars.toc](./GamepadAutoBars/GamepadAutoBars.toc), then push a matching `v`-prefixed semantic version tag from an up-to-date `main`. The release fails if the tag doesn't match. The [release workflow](.github/workflows/release.yml) builds the archive and creates the GitHub Release. It can also upload the archive to CurseForge and Wago Addons.

```bash
git tag -a v0.0.1 -m "Release v0.0.1"
git push origin v0.0.1
```

Each upload needs a repository variable and a secret. The workflow skips the upload if the variable is missing.

- CurseForge uses `CURSEFORGE_PROJECT_ID` and `CURSEFORGE_TOKEN`
- Wago Addons uses `WAGO_PROJECT_ID` and `WAGO_TOKEN`

[docs/publishing.md](./docs/publishing.md) lists what to enter on both sites, including for manual uploads. Both sites use the text from [docs/add-on-page.md](./docs/add-on-page.md). After editing it, paste the updated text into both pages.

This add-on is not affiliated with Blizzard Entertainment or Valve.
