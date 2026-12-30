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
- Updates your action bars when you move or remove actions in WoW's [gamepad bar editor](#gamepad-bar-editor). Nothing else changes your action bars

## Getting started

You need World of Warcraft: Forever and a controller that works in it.

Copy the [`GamepadAutoBars`](./GamepadAutoBars) folder into WoW's `AddOns` folder:

```bash
git clone https://github.com/andornaut/GamepadAutoBars.git
cp -r GamepadAutoBars/GamepadAutoBars "/path/to/World of Warcraft/_forever_/Interface/AddOns/"
```

Restart WoW, then turn on Gamepad (Alpha) mode in WoW's options. To check the default setup, try <kbd>RT</kbd> + <kbd>A</kbd>. It uses the first action on Action Bar 1 or your current form or stance bar, skipping items and trade skills.

To update, replace the add-on folder and restart WoW.

If you have a 2026 Steam Controller, [Steam Controller Companion](https://github.com/andornaut/SteamControllerCompanion) lets you choose what the back buttons do. It also switches Steam and WoW between gamepad mode and mouse and keyboard mode at the same time. You can use either add-on on its own.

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

Choose a source under "Fill with". If two rows use the same source, the lower row continues where the upper one stops. "Consumables" supplies up to four items, so only the first such row gets them. "Commands" and "Pet commands" repeat in the same places on each row.

Under "If empty", choose a second source for any buttons left empty. The default is "None" for every row.

- The add-on fills all rows from "Fill with" before it uses "If empty". Choosing the same source in both columns adds nothing
- "If empty" skips actions already shown unless both copies come from action bars
- "Leave as it is" turns off "If empty" for that row but saves your choice for later

### Gamepad bar editor

With "Enable automatic gamepad bars" on, WoW's gamepad bar editor shows Action Bars 1 to 8 across the top of the screen, including hidden bars. If your gamepad buttons use a form or stance bar, you'll see that bar too. The icons update as you make changes. A dim icon means no gamepad button shows that action.

Edits to the action bars at the top update your gamepad bars right away:

- To move an action, drag its icon to another button with the mouse, or click the icon and then the other button
- To remove an action, drop it outside the action bars

When you close the editor, your action bars match the new order on your gamepad bars. This works even if you chose the action bar under "If empty".

- If you move an action to an empty button, it goes next to the others. The gap closes on the gamepad bar
- If you move an action to a row that uses a different action bar, it moves to that bar
- If you remove an action, it comes off its action bar too

The add-on undoes the edit and tells you why in chat if you do any of the following:

- Move an action from an action bar to an automatic row with no action bar in either column
- Move a spell to another bar where it would be lost because it also counts as a class ability
- Add an action to a full action bar without making room for it
- Close the editor while you're still moving an action

If you drop an icon from the top of the screen onto a gamepad button the add-on fills, it goes back to its action bar. You'll see a message in chat.

## Configuration

Outside combat, type `/gab` or open the options from the add-on menu by the minimap. Your choices apply to every character on your account.

In gamepad mode, choose "Edit the gamepad bars" at the bottom of the page to open WoW's editor outside combat. To reset all options, choose "Reset to defaults", then "Press again to reset".

[![Options](./screenshots/options.png)](./screenshots/options.png)

Point to either dropdown in a row under "Gamepad bars" with the mouse or gamepad cursor. The text beside the row shows what's on its buttons. For example:

- "2 consumables · 2 from Action Bar 2" when "If empty" filled two buttons
- "2 consumables · 2 empty slots" when two buttons stayed empty
- "4 still loading" while WoW loads the items or macros
- "1 not allowed by WoW" when WoW refused an action

If the first row set to "Consumables" has too few items, you may see a message like "Found no usable bandage in your bags." The add-on skips this message if WoW hasn't loaded all the item data. The text updates when your bags or options change.

Type [`/gab consumables`](#consumables) to see which items the add-on found in your bags.

### Sources

| Source            | Contents                                                                                                                                           |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- |
| Action Bar 1 to 8 | The actions on that action bar, even if WoW doesn't show it                                                                                        |
| Class abilities   | The totem you picked in each of WoW's totem menus, or your forms, stances or auras                                                                 |
| Trade skills      | Skills you use in the world, then profession windows, then other skills. Unavailable skills come last, like Fishing without a fishing pole in hand |
| Consumables       | [Potions, combat items, bandages, food, drink, scrolls and elixirs](#consumables)                                                                  |
| Commands          | Commands for targeting, following and attacking, listed below                                                                                      |
| Pet commands      | Attack, Follow, Passive, Stay, Defensive and Assist. Any character can set them up, but only hunters and warlocks can use them                     |
| None              | Empty buttons                                                                                                                                      |
| Leave as it is    | Whatever you put on the buttons in WoW's gamepad bar editor                                                                                        |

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

Here are the default commands for each button:

| In the options | Letter button | Commands    | Pet commands |
| -------------- | ------------- | ----------- | ------------ |
| Top            | Y             | Party 1     | Pet Follow   |
| Right          | B             | Assist      | Pet Assist   |
| Bottom         | A             | Self        | Pet Stay     |
| Left           | X             | Last Target | Pet Attack   |

"None" leaves the button empty unless "If empty" fills it.

Commands and pet commands use general macros with the names shown on the buttons:

- When a row uses a command, the add-on creates the macro if it's missing and keeps it up to date
- If your general macro list is full, free a slot and enter `/reload` to create a missing command
- If you edit a macro, the add-on leaves it alone
- You can delete a macro once no row uses it. Otherwise the add-on recreates it with its original icon and text

"Skip trade skills on bars" and "Skip items on bars" are on by default. Both apply to every row filled from an action bar.

Turn off "Enable automatic gamepad bars" to put your gamepad bars back to how they were before the add-on filled them. Buttons that were empty then are empty again. Rows set to "Leave as it is" don't change.

The gamepad bars can't change in combat, so changes take effect when it ends.

### Consumables

Choose a kind of item for each button. By default, the left and right buttons show potions. The top and bottom buttons show combat items or bandages. If you choose the same kind twice, you can get two different types, such as a mana potion and a healing potion.

| Kind                      | Contents, most important first                                            |
| ------------------------- | ------------------------------------------------------------------------- |
| Health and mana potions   | Mana potion, healing potion                                               |
| Combat items and bandages | Healthstone, item that gives energy or rage, like Thistle Tea, bandage    |
| Food and drink            | Drink, food                                                               |
| Other                     | Scroll or elixir, item with another short effect, like a Swiftness Potion |

If you run out of a kind, the add-on tries your "1st choice" through "4th choice" before it uses "If empty". It tries every type in each kind before moving on to the next. The default order is potions, combat items and bandages, food and drink, then other items.

Each type gets one button unless it's in "Other". A second mana potion wouldn't help because it shares a cooldown with the first. When you run out of the best one, the next best takes its place.

The add-on puts these items on their preferred buttons when it can. It fills the remaining buttons clockwise from the top.

| Type           | Button |
| -------------- | ------ |
| Mana potion    | Right  |
| Healing potion | Left   |
| Drink          | Bottom |
| Food           | Top    |

Here's how the add-on chooses the best item of each type:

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

The add-on also checks whether WoW lets you use bandages, items that give energy or rage, and items in "Other". For example, it skips a bandage that needs more First Aid. The order of your bags doesn't matter.

Items that work only in a particular region, in battlegrounds or on certain targets come last in their kind. The add-on counts restricted healing and mana potions as "Other". It looks for restrictions mostly in English descriptions, so it may rank these items higher in other languages. It doesn't check where you are or what you're targeting.

A button set to "None" stays empty unless "If empty" fills it. In the list of choices, the add-on skips "None" and repeated kinds. Other consumables, like fireworks, never get a button.

The add-on recognizes the usual healing, mana and rejuvenation potions, Healthstones and bandages in every language. For other items, it uses the item type and description. This works best in English. In other languages, food, drink and items that give energy or rage may be missing or on a different button. This is more likely in languages where word endings change, such as Russian.

In chat, `/gab consumables` lists each consumable once, in order of item ID. You'll see both WoW's item type and how the add-on classified it. For example:

```text
118 [Minor Healing Potion] · Potion (1) · healing potion (Health and mana potions)
1710 [Greater Healing Potion] · Potion (1) · healing potion (Health and mana potions) · skipped, needs level 21
```

You may also see "not recognized" or "still loading, try again soon". Other reasons for skipping an item include "not for your class" and "WoW says you can't use it".

## Developing

You need Docker and GNU Make to run the tests and lint checks.

```bash
make check    # tests and lint, in containers
make test     # Lua tests
make lint     # luacheck, Prettier, markdownlint and shellcheck
make package  # build dist/GamepadAutoBars-<version>.zip and its .sha256 checksum (requires zip and sha256sum)
```

`npm install` adds a commit hook that formats the staged files with Prettier.

The [tests](./tests) run the add-on against a [stand-in for WoW's API](./tests/wow.lua).

After you add or edit Lua files in the `AddOns` folder, type `/reload` in WoW. Restart WoW to load new images.

Edit the icon in [`media/icon.svg`](./media/icon.svg). WoW skips pixels when it shrinks large images, so the icon can look grainy in the add-on list. Use these commands to make a 64 × 64 TGA for WoW and a PNG for the add-on sites.

```bash
rsvg-convert -w 1024 media/icon.svg \
  | convert - -resize 64x64 -alpha set -orient TopLeft -depth 8 -compress none GamepadAutoBars/Icon.tga
rsvg-convert -w 400 media/icon.svg -o media/logo.png # For the add-on sites
```

The command icons are drawn in [`media/commands`](./media/commands) and converted the same way into [`GamepadAutoBars/Commands`](./GamepadAutoBars/Commands). Pet commands use the icons from WoW's pet bar.

### Releasing

Set `Version` in [GamepadAutoBars.toc](./GamepadAutoBars/GamepadAutoBars.toc) and bring `main` up to date. Tag `main` with the same semantic version prefixed by `v`, then push the tag. For example:

```bash
git tag -a v0.0.4 -m "Release v0.0.4"
git push origin v0.0.4
```

The [release workflow](.github/workflows/release.yml) checks that the tag matches the add-on version before it builds the archive and creates a GitHub release.

For automatic uploads, set a repository variable for the project ID and a secret for the API key. The workflow skips sites without a project ID.

- CurseForge uses `CURSEFORGE_PROJECT_ID` and `CURSEFORGE_TOKEN`
- Wago Addons uses `WAGO_PROJECT_ID` and `WAGO_TOKEN`

See the [submission guide](./docs/curseforge-submission.md) for the project details and manual upload settings. If you edit the description, paste the updated text into both sites.

This add-on is not affiliated with Blizzard Entertainment.
