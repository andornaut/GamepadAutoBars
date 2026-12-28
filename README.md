# Gamepad Auto Bars

[![Test](https://github.com/andornaut/GamepadAutoBars/actions/workflows/test.yml/badge.svg?branch=main&event=push)](https://github.com/andornaut/GamepadAutoBars/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/license/MIT)

Gamepad Auto Bars is an add-on for World of Warcraft: Forever that fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables.

[![Gamepad bars filled by Gamepad Auto Bars](./screenshots/bars.png)](./screenshots/bars.png)

## Features

- Fills WoW's own [gamepad bars](#gamepad-bars) from your action bars, in order and without gaps
- Shows [class abilities](#sources) like totems, forms, stances and auras without taking up space on an action bar
- Shows your [trade skills](#sources) and the best [potions, combat items, food and drink](#consumables) in your bags
- Lets you [choose](#configuration) what goes on each group of four buttons
- Moves an action on your action bar when you move it in WoW's [gamepad bar editor](#gamepad-bar-editor). Nothing else changes your action bars

## Getting started

You need World of Warcraft: Forever and a controller that works in it.

Copy the [`GamepadAutoBars`](./GamepadAutoBars) folder into WoW's `AddOns` folder:

```bash
git clone https://github.com/andornaut/GamepadAutoBars.git
cp -r GamepadAutoBars/GamepadAutoBars "/path/to/World of Warcraft/_forever_/Interface/AddOns/"
```

Restart WoW, then turn on Gamepad (Alpha) mode in WoW's options. To check that it works, press <kbd>RT</kbd> + <kbd>A</kbd>. It uses the first action on Action Bar 1.

If you have a 2026 Steam Controller, see the separate add-on [Steam Controller Companion](https://github.com/andornaut/SteamControllerCompanion).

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
| <kbd>LT</kbd> + <kbd>RT</kbd> + <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd> | Class abilities                                                |
| <kbd>LT</kbd> + <kbd>RT</kbd> + D-pad                                                  | Action Bar 4                                                   |

The add-on fills <kbd>A</kbd>, <kbd>X</kbd>, <kbd>Y</kbd>, <kbd>B</kbd> in that order. On the D-pad, it goes up, right, down, left. It skips empty buttons on your action bars, so only the order matters.

If two rows have the same choice, the lower row continues where the upper row stops. For "Commands" and "Pet commands", each row shows the same four commands in the same places.

"Fill with" sets the source of a row, and "If empty" sets a second one for any buttons left empty:

- "If empty" is "None" for every row by default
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

Open the options with `/gab` or from the add-on menu by the minimap. [`/gab consumables`](#consumables) lists the consumables in your bags instead. The options apply to every character on your account. At the bottom, "Edit the gamepad bars" opens WoW's gamepad bar editor and "Reset to defaults" resets everything on the page.

[![Options](./screenshots/options.png)](./screenshots/options.png)

When the gamepad cursor or the mouse is on a row under "Gamepad bars", the text beside it shows what the add-on put on its buttons, such as:

- "2 consumables · 2 from Action Bar 2" when "If empty" filled two buttons
- "2 consumables · 2 empty slots" when nothing did
- "4 still loading" while WoW loads the items or macros
- "1 not allowed by WoW" when WoW refused an action

If the first row set to "Consumables" isn't full of them, the text also names what's missing, such as "Found no usable bandage in your bags." It leaves this out if WoW has no data for one of your items. The text updates when your bags or the options change.

### Sources

| Source            | Contents                                                                                                                                                  |
| ----------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Action Bar 1 to 8 | The actions on that action bar, even if WoW doesn't show it                                                                                               |
| Class abilities   | The totem you picked in each of WoW's totem menus, or your forms, stances or auras                                                                        |
| Trade skills      | Skills you use in the world, like Fishing, then profession windows. Skills you can't use right now come last, like Fishing without a fishing pole in hand |
| Consumables       | [Potions, combat items, bandages, food, drink, scrolls and elixirs](#consumables)                                                                         |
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

- When a row uses a command, the add-on creates the macro if it's missing and keeps it up to date
- If you edit a macro, the add-on leaves it alone
- You can delete a macro once nothing uses it. If it's still in use, it comes back with its original icon and text

"Skip trade skills on bars" and "Skip items on bars" are on by default. Both apply to every row filled from an action bar.

Turn off "Enable automatic gamepad bars" to revert your gamepad bars to how they were before the add-on filled them. Buttons that were empty then are empty again. Rows set to "Leave as it is" don't change.

The gamepad bars can't change in combat, so changes take effect when it ends.

### Consumables

Use "1st choice" through "4th choice" to choose which kinds of items get buttons first. Here are the defaults:

| Choice | Kind                      | Contents, most important first                          | D-pad                |
| ------ | ------------------------- | ------------------------------------------------------- | -------------------- |
| 1st    | Potions                   | Mana potion                                             | Right                |
|        |                           | Healing potion                                          | Left                 |
| 2nd    | Combat items and bandages | Healthstone                                             | Left, or up if taken |
|        |                           | Item that gives energy or rage, like Thistle Tea        | Up, or down if taken |
|        |                           | Bandage                                                 | Left, or up if taken |
|        |                           | Item with another short effect, like a Swiftness Potion | Up, or down if taken |
| 3rd    | Food and drink            | Drink                                                   | Down                 |
|        |                           | Food                                                    | Up                   |
| 4th    | Scrolls and elixirs       | Items with effects that last for minutes                | Any free direction   |

If an item's usual direction is taken, it can go on any free direction. A later choice only gets the buttons that earlier choices leave free. If there aren't enough buttons for a whole choice, the last items in its list go without.

Each line of the table first gets one item, the best one in your bags. Scrolls and elixirs can fill several buttons, best first. If buttons are still empty, the add-on starts again from your 1st choice with the next best items, such as a second healing potion. Buttons stay empty only when you have no more items of the kinds you chose. The add-on picks the best item like this:

| Step | Rule                                                   |
| ---- | ------------------------------------------------------ |
| 1    | Skip items that need a higher level than yours         |
| 2    | Skip items your class can't use, as listed below       |
| 3    | Take the item with the highest item level              |
| 4    | If two are equal, take the one with the higher item ID |

| Items                  | Classes                        |
| ---------------------- | ------------------------------ |
| Mana potions and drink | All except warriors and rogues |
| Items that give energy | Rogues and druids              |
| Items that give rage   | Warriors and druids            |

The add-on also skips bandages, scrolls, elixirs and items with a short effect that WoW says you can't use, such as a bandage that needs more First Aid. The order of your bags doesn't matter.

Items that only work in some situations come after the best items of all your choices, but before the next best ones. These are items for one region, for battlegrounds or for one kind of target, for example. The add-on doesn't check your situation. The add-on finds most of them by their English description, so in other languages some may come earlier.

Choose "None" to skip a choice. Choosing the same kind again adds nothing. The add-on only uses the kinds you choose. Other consumables, like fireworks, never get a button.

In every language, the add-on recognizes the usual healing, mana and rejuvenation potions, Healthstones and bandages. It recognizes other items by their type and description, which works best in English. In other languages, some of these may be missing or get a different button, such as food, drink and items that give energy or rage. That's most likely in languages that change the endings of words, like Russian.

To see how the add-on reads your items, enter `/gab consumables`. It lists each consumable in your bags in chat, sorted by item ID, with its type in WoW and what the add-on recognized it as:

```text
118 [Minor Healing Potion] · Potion (1) · healing potion (Potions)
1710 [Greater Healing Potion] · Potion (1) · healing potion (Potions) · skipped, needs level 21
```

An item can also be "not recognized" or "still loading". Besides its level, an item can be skipped because it's "not for your class" or because "WoW says you can't use it".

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
git tag -a v0.0.2 -m "Release v0.0.2"
git push origin v0.0.2
```

Each upload needs a repository variable and a secret. The workflow skips the upload if the variable is missing.

- CurseForge uses `CURSEFORGE_PROJECT_ID` and `CURSEFORGE_TOKEN`
- Wago Addons uses `WAGO_PROJECT_ID` and `WAGO_TOKEN`

[docs/publishing.md](./docs/publishing.md) lists what to enter on both sites, including for manual uploads. Both sites use the text from [docs/add-on-page.md](./docs/add-on-page.md). After editing it, paste the updated text into both pages.

This add-on is not affiliated with Blizzard Entertainment.
