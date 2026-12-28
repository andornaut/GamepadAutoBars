# CurseForge submission

What to enter for Gamepad Auto Bars on [CurseForge](https://authors.curseforge.com), in the order of its forms. [Wago Addons](#wago-addons) uses the same text.

The description and changelog are for version 0.0.3. Version 0.0.2 doesn't have [these changes](#changelog), so paste the description when you upload the new file.

## Project

| Field                 | Value                                                                              |
| --------------------- | ---------------------------------------------------------------------------------- |
| Name                  | Gamepad Auto Bars                                                                  |
| Summary               | [Copy from below](#summary)                                                        |
| Description           | [Copy from below](#description), as Markdown                                       |
| Logo                  | [`media/logo.png`](../media/logo.png), 400x400                                     |
| Main category         | Action Bars                                                                        |
| Additional categories | HUDs, Miscellaneous, if available                                                  |
| License               | MIT                                                                                |
| Source                | `https://github.com/andornaut/GamepadAutoBars`                                     |
| Issues                | `https://github.com/andornaut/GamepadAutoBars/issues`                              |
| Images                | [`bars.png`](../screenshots/bars.png), [`options.png`](../screenshots/options.png) |

### Summary

```text
Fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables
```

### Description

```markdown
Gamepad Auto Bars is an add-on for World of Warcraft: Forever that fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables.

## Features

- Fills the gamepad bars from your action bars, in order and without gaps
- Finds your trade skills and class abilities such as totems, forms, stances and auras
- Picks the best potions, Healthstones, bandages, food and drink in your bags that your class can use
- Lets you choose what goes on each group of four buttons, and shows in the options what each group holds
- Shows your action bars while WoW's gamepad bar editor is open. If you move an action in the editor, it moves on your action bar too

## Getting started

Install the add-on and turn on Gamepad (Alpha) mode in WoW's options. Hold RT, LT or both to see your actions. Enter `/gab` to open the options.

## Consumables

The D-pad shows consumables like this by default. You can change the items for each button in the options.

| Button         | Items                                     |
| -------------- | ----------------------------------------- |
| Left           | Healing potion                            |
| Right          | Mana potion                               |
| Top and bottom | Healthstone, energy or rage item, bandage |

If you run out of these, their buttons show other potions or combat items, then food and drink, then other items such as scrolls and elixirs. You can change this order too.

You get one button per type of item, such as healing potions, with the highest item level that you can use. Scrolls, elixirs and similar items can get several. Enter `/gab consumables` to see how the add-on reads each item in your bags.

The usual healing and mana potions, Healthstones and bandages work in every language. Other consumables work best in English. If you play in another language, some of them, such as food and drink, may be missing from your gamepad bars.

## More

If you have a 2026 Steam Controller, see the separate add-on [Steam Controller Companion](https://github.com/andornaut/SteamControllerCompanion).

The [source and the full guide](https://github.com/andornaut/GamepadAutoBars) are on GitHub, where you can also report problems.

This add-on is not affiliated with Blizzard Entertainment.
```

## File

Download the archive from the GitHub release, or run `make package` to build it.

| Field        | Value                                                                      |
| ------------ | -------------------------------------------------------------------------- |
| File         | `GamepadAutoBars-<version>.zip`                                            |
| Display name | `GamepadAutoBars-<version>`                                                |
| Release type | Release                                                                    |
| Game version | WoW Forever 1.60.1, which is `Interface` 16001 in the add-on's `.toc` file |
| Changelog    | [Copy from below](#changelog), as Markdown                                 |

### Changelog

Changes in 0.0.3:

```markdown
- Choose what each D-pad button shows, such as potions or combat items, and what replaces it when you run out
- Consumables are chosen by item level, and only if your class and level can use them
- The usual healing and mana potions, Healthstones and bandages work in every language
- In the options, each automatic row shows what it holds. The first row set to "Consumables" can also list missing items
- `/gab consumables` lists how the add-on reads each item in your bags
- "If empty" is now "None" for every row by default. Your own choices don't change
- The Steam Controller controls moved to a separate add-on, [Steam Controller Companion](https://github.com/andornaut/SteamControllerCompanion)
```

## Wago Addons

Enter the same values on [Wago Addons](https://addons.wago.io/developers), except that the release type is Stable.

## Automatic uploads

The release workflow can upload each new version to both sites. For each site, set the project ID and API key as described under [Releasing](../README.md#releasing). Without the ID, the workflow skips that site and you need to upload the file by hand. It uses the GitHub release notes as the changelog, and it doesn't change the summary, description or images.
