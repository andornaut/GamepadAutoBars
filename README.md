# Gamepad Auto Bars

[![Test](https://github.com/andornaut/GamepadAutoBars/actions/workflows/test.yml/badge.svg?branch=main&event=push)](https://github.com/andornaut/GamepadAutoBars/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/license/MIT)

Gamepad Auto Bars is a World of Warcraft Forever addon that fills WoW's gamepad bars automatically. It works with any controller, and an optional part adds the pads and back buttons of the 2026 Steam Controller.

[![Gamepad bars filled by Gamepad Auto Bars](./screenshots/bars.png)](./screenshots/bars.png)

## Features

With any controller:

- Fills WoW's own [gamepad bars](#gamepad-bars) from your action bars, in order and without gaps
- [Class abilities](#sources): totems, forms, stances and auras, without putting them on a bar
- [Trade skills](#sources) and the best [potions, bandages, food and drink](#consumables) in your bags
- [Configurable](#configuration): choose what each group of four buttons shows
- Move an action in WoW's [gamepad bar editor](#gamepad-bar-editor), and it moves on your action bar too. Nothing else changes your action bars

With the 2026 Steam Controller and the included [Steam layout](#steam-controller):

- Right pad as a mouse, left pad to zoom. On both, one tap or press selects and two use
- Choose what the four back buttons do, and holding <kbd>View</kbd> or <kbd>Menu</kbd>

## Getting started

Requires World of Warcraft Forever and a controller that works in it.

Copy the [`GamepadAutoBars`](./GamepadAutoBars) folder into WoW's `AddOns` folder:

```bash
git clone https://github.com/andornaut/GamepadAutoBars.git
cp -r GamepadAutoBars/GamepadAutoBars "/path/to/World of Warcraft/_forever_/Interface/AddOns/"
```

Restart WoW, then turn on Gamepad (Alpha) mode in its options. To check that it works, press <kbd>RT</kbd> + <kbd>A</kbd>: it uses the first action on Action Bar 1.

With a Steam Controller, also [set up its layout](#set-up-the-steam-layout).

To update, replace the addon folder and restart WoW.

## Usage

### Gamepad bars

Each group of four buttons takes its actions from one [source](#sources):

| Group                                                                                  | Default source                                          |
| -------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| D-pad                                                                                  | Consumables                                             |
| <kbd>RT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>, then D-pad     | Action Bar 1. A form or stance uses its own bar instead |
| <kbd>LT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>                 | Action Bar 2                                            |
| <kbd>LT</kbd> + D-pad                                                                  | Commands                                                |
| <kbd>LT</kbd> + <kbd>RT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd> | Class abilities, then Action Bar 3                      |
| <kbd>LT</kbd> + <kbd>RT</kbd> + D-pad                                                  | Action Bar 4                                            |

Actions go to <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>, or to D-pad up, right, down, left. Empty buttons on a bar are skipped, so only the order matters.

Groups with the same source share it: the first group takes four actions, and the next continues where it stopped. Commands and pet commands instead keep their places: each group shows the same four.

"Fill with" in the options names the source of a group, and "If empty" a second source for the buttons that the first leaves empty:

- It is None by default, except for <kbd>LT</kbd> + <kbd>RT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>
- It takes only what no group shows from its first source, so choosing the same source twice adds nothing
- An action gets no second button, unless it is on two action bars
- After Consumables, a button can change: when you run out of potions, it shows an action from the second source

### Gamepad bar editor

While WoW's gamepad bar editor is open, the top of the screen shows action bars 1 to 8, even those that WoW does not show, and the bar of your form or stance. The pictures follow each change as you make it, and actions that no gamepad button shows are dimmed. They appear only while "Enable automatic gamepad bars" is on.

You can also change your action bars there, and the gamepad bars follow at once:

- To move an action, drag its picture to another button of any of these bars with the mouse, or click the picture and then the other button
- To remove an action, drop it outside the bars, as on WoW's own bars

When you close the editor, your action bars take the order of the gamepad bars:

- An action moved to an empty button goes next to the others, and the gap that it left closes
- An action moved to another group moves to that group's action bar
- An action removed from a gamepad bar is removed from its action bar

Only groups with an action bar as a source keep changes. In these cases the changes made on the gamepad bars are undone, and a chat message says so:

- You moved an action from an action bar to consumables, trade skills or commands
- You moved an action to an action bar that is full
- You closed the editor while you were still moving an action

A picture dropped on a gamepad button that the addon fills goes back to its action bar, also with a message.

## Configuration

Open the options with `/gab` or from the addon menu by the minimap. They apply to every character on the account. At the bottom, "Edit the gamepad bars" opens WoW's gamepad bar editor, and "Reset to defaults" resets everything on the page.

[![Options](./screenshots/options.png)](./screenshots/options.png)

### Sources

| Source            | Contents                                                                                                                                                    |
| ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Action Bar 1 to 8 | The actions on that bar. A bar that WoW does not show works too                                                                                             |
| Class abilities   | The totem picked in each of WoW's totem menus, or your forms, stances or auras                                                                              |
| Trade skills      | Skills that act on the world, such as Fishing, then profession windows. Skills you cannot use now come last, such as Fishing without a fishing pole in hand |
| Consumables       | [Potions, bandages, food, drink, scrolls and elixirs](#consumables)                                                                                         |
| Commands          | Targeting, following and attacking, as listed below                                                                                                         |
| Pet commands      | Attack, follow, passive, stay, defensive and assist. Only for hunters and warlocks                                                                          |
| None              | Empty buttons                                                                                                                                               |
| Leave as it is    | Whatever you set with WoW's own gamepad bar editor                                                                                                          |

| In the options           | On the button  | Effect                                                          |
| ------------------------ | -------------- | --------------------------------------------------------------- |
| Assist (target's target) | Assist         | Selects your target's target                                    |
| Attack target            | Attack         | Attacks your target. Pressing it again does not stop the attack |
| Follow target            | Follow         | Follows the player you have selected                            |
| Set focus                | Set Focus      | Makes your target your focus                                    |
| Target focus             | To Focus       | Selects your focus                                              |
| Target last target       | Last Target    | Selects what you had selected before                            |
| Target next enemy        | Next Enemy     | Selects the next enemy                                          |
| Target party 1 to 4      | Party 1 to 4   | Selects that member of the party. WoW does not count you        |
| Target previous enemy    | Previous Enemy | Selects the previous enemy                                      |
| Target self              | Self           | Selects yourself                                                |

"Top", "Right", "Bottom" and "Left" in the options set the command on each button, and "None" leaves it empty. By default these are Party 1, Assist, Self and Last Target, and for pets Follow, Assist, Stay and Attack. Every character can set the pet commands, but only hunters and warlocks get them on their buttons.

Commands and pet commands are general macros named as on their buttons, such as Assist and Pet Attack:

- The addon creates those that are missing when a group or a Steam Controller button uses them, and keeps them up to date
- You can edit them, and the addon then leaves them alone
- You can delete them once nothing uses them. A deleted one that is still in use comes back with its original icon and text

"Skip trade skills on bars" and "Skip items on bars" (both on by default) apply to every action bar source.

Turn off "Enable automatic gamepad bars" to put back what the gamepad bars held before the addon changed them. Your other choices are kept. Groups set to "Leave as it is" keep what they hold now.

The bars cannot change in combat. Changes apply when it ends.

### Consumables

"1st choice" to "4th choice" in the options set which kind gets a button first. By default:

| Choice | Kind                | Contents                                                                                                     | D-pad              |
| ------ | ------------------- | ------------------------------------------------------------------------------------------------------------ | ------------------ |
| 1st    | Potions             | Best mana potion, healing potion                                                                             | Right, left        |
|        |                     | Healthstone                                                                                                  | Left, else up      |
|        |                     | Best item that gives energy or rage, such as Thistle Tea, or else a short effect, such as a Swiftness Potion | Up, else down      |
| 2nd    | Bandages            | Best bandage                                                                                                 | Left, else up      |
| 3rd    | Food and drink      | Best drink, food                                                                                             | Down, up           |
| 4th    | Scrolls and elixirs | Items that last for minutes                                                                                  | Any free direction |

When its direction is taken, an item goes to any free one. When there are too few, mana potions come before healing potions, then Healthstones, then other potions, and drink before food. "None" leaves a choice out, and a kind that is not chosen is not used. Other consumables, such as fireworks, never get a button.

Items are recognized by their English descriptions, so this source stays empty or incomplete in other languages.

## Steam Controller

This part is optional and off by default. It needs a 2026 Steam Controller and the WoW Forever layout in Steam. The addon cannot add the layout to Steam or check that it is in use, and without it these options do nothing.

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
   | From Steam, as a game that you added   | That game's controller settings. The layout is active only in WoW |
   | Outside Steam, such as from Battle.net | Settings, Controller, Desktop Layout                              |

1. In WoW, enter `/gab` and tick "Enable Steam layout"

To check that it works, press <kbd>R4</kbd>: the map opens. If it does not, choose the layout in Steam again. When an update changes the layout file, copy it again and restart Steam.

On Linux, Proton can show WoW the controller twice, and WoW then sees every button past the layout. If holding View shows "No interface frame to focus", start WoW with these environment variables:

```text
SDL_GAMECONTROLLER_IGNORE_DEVICES=0x28de/0x1302,0x28de/0x1303,0x28de/0x1304
PROTON_DISABLE_HIDRAW=0x28DE/0x1302,0x28DE/0x1303,0x28DE/0x1304
```

WoW can also ignore the controller if you turn it on, or start Steam, after WoW has started. If only the pads work then, start WoW with this variable too:

```text
SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=1
```

### Controls

| Control                                    | Action                                               |
| ------------------------------------------ | ---------------------------------------------------- |
| Right pad                                  | Move the mouse. Tap or press to select, twice to use |
| Left pad                                   | Swipe up or down to zoom. Tap or press as above      |
| <kbd>L4</kbd>                              | Auto-run                                             |
| <kbd>L5</kbd>                              | Travel                                               |
| <kbd>R4</kbd>                              | Map                                                  |
| <kbd>R5</kbd>                              | Bags                                                 |
| Hold <kbd>View</kbd>                       | Switch gamepad mode on or off                        |
| Hold <kbd>Menu</kbd>                       | Edit the gamepad bars                                |
| All others, and a short press of those two | WoW's own                                            |

The options change what the back buttons and the two holds do. The holds can switch gamepad mode, edit the gamepad bars or open the Gamepad Auto Bars options. Besides WoW's windows, the back buttons offer every command and pet command from the tables above, so a trigger's buttons can hold a normal action bar instead. These work even with automatic gamepad bars off. Travel is a random favorite mount if you can ride one, else Travel Form or Ghost Wolf. Without any of these it does nothing.

Switching gamepad mode goes between Gamepad (Alpha) mode and WoW's mouse and keyboard mode, except in combat. WoW reloads its interface each time, which takes a few seconds. A notice names the new mode first, and you can then let go. Use mouse and keyboard mode to rearrange your action bars where you normally see them: the gamepad bars follow.

What the pads do, their haptics, sensitivity and tap timing are set in Steam, because an addon cannot change them. By default, only pressing a pad gives a light click, a faster swipe moves the pointer further, and the pointer and the zoom stop when your finger does.

While this part is on in gamepad mode, a left click in the world only selects, even with WoW's "Interact on Left Click" on. Dragging with the left mouse button then does not turn the camera, and the right button still does. Windows and buttons get normal clicks.

### Keys sent by the layout

| Control                                     | Key                                                                                                  |
| ------------------------------------------- | ---------------------------------------------------------------------------------------------------- |
| Either pad, on press                        | <kbd>Ctrl</kbd>+<kbd>F11</kbd>                                                                       |
| <kbd>L4</kbd>                               | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F11</kbd>                                                      |
| <kbd>L5</kbd>, <kbd>R4</kbd>, <kbd>R5</kbd> | <kbd>Shift</kbd>+<kbd>F11</kbd>, <kbd>Ctrl</kbd>+<kbd>F12</kbd>, <kbd>Shift</kbd>+<kbd>F12</kbd>     |
| Hold <kbd>View</kbd>                        | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F12</kbd>, then <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F9</kbd> |
| Hold <kbd>Menu</kbd>                        | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>F10</kbd>                                                      |

While this part is on, the addon uses these keys in place of anything you bound to them.

## Developing

Requires Docker and GNU Make.

```bash
make check    # tests and lint, in containers
make test     # Lua tests
make lint     # luacheck, Prettier, markdownlint and shellcheck
make package  # build dist/GamepadAutoBars-<version>.zip (requires zip)
```

`npm install` adds a commit hook that formats the staged files with Prettier.

The [tests](./tests) run the addon against a [stand-in for WoW's API](./tests/wow.lua). After changing or adding Lua files in the AddOns folder, enter `/reload` in WoW. A new picture needs a restart.

The icon is drawn in [`media/icon.svg`](./media/icon.svg). WoW reads a 64 x 64 TGA version. WoW skips pixels when it shrinks a larger one, which makes the icon in the addon list noisy:

```bash
rsvg-convert -w 1024 media/icon.svg \
  | convert - -resize 64x64 -alpha set -orient TopLeft -depth 8 -compress none GamepadAutoBars/Icon.tga
rsvg-convert -w 400 media/icon.svg -o media/logo.png # For the addon sites
```

The pictures of the commands are drawn in [`media/commands`](./media/commands) and converted the same way into [`GamepadAutoBars/Commands`](./GamepadAutoBars/Commands). The pet commands have the icons of WoW's pet bar.

### Releasing

Set `Version` in [GamepadAutoBars.toc](./GamepadAutoBars/GamepadAutoBars.toc), then push a matching `v`-prefixed semantic version tag from an up-to-date `main`. The release fails if the tag does not match. The [release workflow](.github/workflows/release.yml) builds the archive and creates the GitHub Release. It can also upload the archive to CurseForge and Wago Addons.

```bash
git tag -a v0.0.1 -m "Release v0.0.1"
git push origin v0.0.1
```

Each upload needs a repository variable and a secret, and is skipped without the variable: `CURSEFORGE_PROJECT_ID` and `CURSEFORGE_TOKEN`, `WAGO_PROJECT_ID` and `WAGO_TOKEN`. [docs/publishing.md](./docs/publishing.md) lists what to enter on both sites, also for an upload by hand. Their pages have the text of [docs/addon-page.md](./docs/addon-page.md): paste it there after changing it.

This addon is not affiliated with Blizzard Entertainment or Valve.
