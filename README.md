# Steam Skill Mapper

[![Test](https://github.com/andornaut/steam-skill-mapper/actions/workflows/test.yml/badge.svg?branch=main&event=push)](https://github.com/andornaut/steam-skill-mapper/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/license/MIT)

Steam Skill Mapper is a World of Warcraft Forever addon and Steam Input layout that fill WoW's gamepad bars automatically and add the pads and back buttons of the 2026 Steam Controller

[![Gamepad bars filled by Steam Skill Mapper](./screenshots/bars.png)](./screenshots/bars.png)

## Features

- Fills WoW's own [gamepad bars](#gamepad-bars) from your action bars, in order and without gaps
- [Class abilities](#sources): totems, forms, stances and auras, without putting them on a bar
- [Trade skills](#sources) and the best [potions, bandages, food and drink](#consumables) in your bags
- [Configurable](#configuration): point each group of four buttons at any source, per character
- [Right pad](#controls) as a mouse, where one tap or press selects and two use
- [Rebindable](#buttons) A, Y and back buttons
- Move an action in WoW's [gamepad bar editor](#gamepad-bar-editor), and it moves on your action bar too. Nothing else changes your action bars

## Installation

Requires World of Warcraft Forever, a 2026 Steam Controller and Steam.

### Addon

Copy the [`SteamSkillMapper`](./SteamSkillMapper) folder into `World of Warcraft/_forever_/Interface/AddOns/`, then restart WoW.

```bash
git clone https://github.com/andornaut/steam-skill-mapper.git
cp -r steam-skill-mapper/SteamSkillMapper "/path/to/World of Warcraft/_forever_/Interface/AddOns/"
```

In WoW, turn on Gamepad (Alpha) mode in the options.

### Steam layout

The addon cannot see the pads and back buttons, so the layout sends keys for them.

1. Copy [`controller_neptune_wow_forever.vdf`](./SteamSkillMapper/SteamLayout/controller_neptune_wow_forever.vdf) into Steam's `controller_base/templates/` folder
1. Restart Steam, which reads new layouts at startup
1. Choose the "WoW Forever" template. If you start WoW outside Steam, set it under Settings, Controller, Desktop Layout. If you added WoW to Steam, set it in that game's controller settings

| Platform      | Templates folder                                                                   |
| ------------- | ---------------------------------------------------------------------------------- |
| Linux         | `~/.local/share/Steam/controller_base/templates/`                                  |
| Linux Flatpak | `~/.var/app/com.valvesoftware.Steam/.local/share/Steam/controller_base/templates/` |
| Windows       | `C:\Program Files (x86)\Steam\controller_base\templates\`                          |

## Usage

### Controls

| Control                             | Action                                               |
| ----------------------------------- | ---------------------------------------------------- |
| <kbd>A</kbd>                        | Select the unit under the pointer                    |
| <kbd>Y</kbd>                        | Jump                                                 |
| <kbd>X</kbd>, <kbd>B</kbd>          | WoW's own: interact or attack, and back              |
| <kbd>LB</kbd>, <kbd>RB</kbd>        | WoW's own: target friends, target enemies            |
| Right pad                           | Move the mouse. Tap or press to select, twice to use |
| Left pad                            | Swipe up or down to zoom                             |
| <kbd>L4</kbd>                       | Escape                                               |
| <kbd>R4</kbd>                       | Map                                                  |
| <kbd>L5</kbd>                       | [Travel](#buttons)                                   |
| <kbd>R5</kbd>                       | Bags                                                 |
| D-pad, <kbd>LT</kbd>, <kbd>RT</kbd> | [Gamepad bars](#gamepad-bars)                        |

### Gamepad bars

Each group of four buttons takes its actions from one [source](#sources):

| Group                                   | Default source                                          |
| --------------------------------------- | ------------------------------------------------------- |
| D-pad                                   | Consumables                                             |
| <kbd>RT</kbd> + letters, then D-pad     | Action Bar 1. A form or stance uses its own bar instead |
| <kbd>LT</kbd> + letters, then D-pad     | Action Bar 2                                            |
| <kbd>LT</kbd> + <kbd>RT</kbd> + letters | Class abilities, then Action Bar 3                      |
| <kbd>LT</kbd> + <kbd>RT</kbd> + D-pad   | Action Bar 4                                            |

Actions go to <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd>, or to D-pad up, right, down, left. Empty buttons on a bar are skipped, so only the order matters.

Groups with the same source share it: the first group takes four actions, and the next continues where it stopped.

### Gamepad bar editor

While WoW's gamepad bar editor is open, the top of the screen shows the action bars behind the gamepad bars. Actions that no gamepad button shows are dimmed. When you close the editor, those bars take the order of the gamepad bars:

- An action moved to an empty button goes next to the others, and the gap that it left closes
- An action moved to another group moves to that group's action bar
- An action removed from a gamepad bar is removed from its action bar

Only groups that show an action bar keep changes. Moving an action from a bar to consumables, class abilities or trade skills is undone.

## Configuration

Open the options with `/ssm` or the minimap button.

[![Options](./screenshots/options.png)](./screenshots/options.png)

### Sources

| Source            | Contents                                                                                                        |
| ----------------- | --------------------------------------------------------------------------------------------------------------- |
| Action Bar 1 to 8 | The actions on that bar. A bar that WoW does not show works too                                                 |
| Class, then Bar 3 | The totem picked in each of WoW's totem menus, or your forms, stances or auras. Action Bar 3 fills what is left |
| Trade skills      | Skills that act on the world, such as Fishing, then profession windows                                          |
| Consumables       | [Potions, bandages, food, drink, scrolls, elixirs and other items](#consumables)                                |
| Leave as it is    | Whatever you set with WoW's own gamepad bar editor                                                              |

"Skip trade skills on bars" (on by default) and "Skip items on bars" (off by default) apply to every action bar source.

"Restore" stops filling the bars and puts back what they held before the addon changed them.

### Buttons

<kbd>A</kbd> and <kbd>Y</kbd> without a trigger, <kbd>R4</kbd>, <kbd>L5</kbd> and <kbd>R5</kbd> can each open a window, jump, target, auto-run, travel or do nothing. <kbd>Y</kbd> can also keep WoW's own target menu.

Travel is a random favorite mount if you can ride one, else Travel Form or Ghost Wolf, else auto-run.

## Details and limitations

- The bars and buttons cannot change in combat. Changes apply when it ends
- The addon turns off WoW's "Interact on Left Click" once per account. With it on, a single click also uses the target
- Haptics, sensitivity and tap timing are set in Steam
- WoW blocks addons from making <kbd>Y</kbd> jump, so the layout sends a key along with <kbd>A</kbd> and <kbd>Y</kbd>. In WoW's menus those keys still act, so <kbd>Y</kbd> can also make you jump
- The options step through choices instead of using dropdowns, because in Gamepad (Alpha) mode a dropdown that an addon opened makes WoW block later actions

### Keys sent by the layout

| Control                                     | Key                                                                                              |
| ------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| Right pad, on press                         | <kbd>Ctrl</kbd>+<kbd>F11</kbd>                                                                   |
| <kbd>A</kbd> without a trigger or bumper    | <kbd>A</kbd> and <kbd>[</kbd>                                                                    |
| <kbd>Y</kbd> without a trigger or bumper    | <kbd>Y</kbd> and <kbd>Numpad \*</kbd>                                                            |
| <kbd>L4</kbd>                               | <kbd>Esc</kbd>                                                                                   |
| <kbd>R4</kbd>, <kbd>L5</kbd>, <kbd>R5</kbd> | <kbd>Ctrl</kbd>+<kbd>F12</kbd>, <kbd>Shift</kbd>+<kbd>F11</kbd>, <kbd>Shift</kbd>+<kbd>F12</kbd> |

While the addon is on, it uses these keys, except <kbd>Esc</kbd>, in place of anything you bound to them.

### Consumables

"1st choice" to "5th choice" in the options set which group gets a button first. By default:

| Choice | Group               | Contents                         | D-pad              |
| ------ | ------------------- | -------------------------------- | ------------------ |
| 1st    | Potions             | Best healing potion, mana potion | Left, right        |
|        |                     | Healthstone                      | Left, else up      |
| 2nd    | Bandages            | Best bandage                     | Left, else up      |
| 3rd    | Food and drink      | Best food, drink                 | Up, down           |
| 4th    | Scrolls and elixirs | Items that last for minutes      | Any free direction |
| 5th    | Other items         | Any other consumable             | Any free direction |

When its direction is taken, an item goes to any free one. "Nothing" leaves a choice out, and a group that is not chosen is not used.

Items are recognized by their English descriptions, so this source stays empty or incomplete in other languages.

## Developing

Requires Docker and GNU Make.

```bash
make check    # tests and lint, in containers
make test     # Lua tests
make lint     # luacheck, Prettier, markdownlint and shellcheck
make package  # build dist/SteamSkillMapper-<version>.zip (requires zip)
```

The [tests](./tests) run the addon against a [stand-in for WoW's API](./tests/wow.lua). After changing a Lua file in the AddOns folder, enter `/reload` in WoW. A new file or a change to the `.toc` needs a restart.

The icon is drawn in [`media/icon.svg`](./media/icon.svg). WoW reads a 128 x 128 TGA version:

```bash
rsvg-convert -w 1024 media/icon.svg \
  | convert - -resize 128x128 -unsharp 0x0.6 -alpha set -orient TopLeft -depth 8 -compress none SteamSkillMapper/Icon.tga
```

### Releasing

Set `Version` in [SteamSkillMapper.toc](./SteamSkillMapper/SteamSkillMapper.toc), then push a matching `v`-prefixed semantic version tag from an up-to-date `main`. The release fails if the tag does not match. The [release workflow](.github/workflows/release.yml) builds the archive and creates the GitHub Release.

```bash
git tag -a v0.0.1 -m "Release v0.0.1"
git push origin v0.0.1
```

This addon is not affiliated with Blizzard Entertainment or Valve.
