# CurseForge submission

What to enter for Gamepad Auto Bars on [CurseForge](https://authors.curseforge.com/#/projects/1907552), in the order of its forms. [Wago Addons](#wago-addons) uses the same text.

The description is for version 0.0.4.

## Project

| Field                 | Value                                                                              |
| --------------------- | ---------------------------------------------------------------------------------- |
| Name                  | Gamepad Auto Bars                                                                  |
| Summary               | [Copy from below](#summary)                                                        |
| Description           | [Copy from below](#description), as Markdown                                       |
| Logo                  | [`media/logo.png`](../media/logo.png), 400x400                                     |
| Main category         | Action Bars                                                                        |
| Additional categories | HUDs, Miscellaneous, if available                                                  |
| License               | MIT License                                                                        |
| Project distribution  | Allow distribution to 3rd party                                                    |
| Comments              | On                                                                                 |
| Source                | `https://github.com/andornaut/GamepadAutoBars`                                     |
| Issues                | `https://github.com/andornaut/GamepadAutoBars/issues`                              |
| Automatic Packaging   | Off                                                                                |
| Images                | [`bars.png`](../screenshots/bars.png), [`options.png`](../screenshots/options.png) |

### Summary

One line of up to 256 characters that doesn't repeat the description:

```text
Fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables
```

### Description

CurseForge wants links to other projects at the bottom and doesn't allow links to downloads hosted elsewhere.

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

If you have a 2026 Steam Controller, see the separate add-on [Steam Controller Companion](https://www.curseforge.com/wow/addons/steam-controller-companion).

The [source and the full guide](https://github.com/andornaut/GamepadAutoBars) are on GitHub, where you can also report problems.

This add-on is not affiliated with Blizzard Entertainment.
```

## File

Download the archive from the GitHub release, or run `make package` to build it.

| Field          | Value                                                                                            |
| -------------- | ------------------------------------------------------------------------------------------------ |
| File           | `GamepadAutoBars-<version>.zip`                                                                  |
| Display name   | `GamepadAutoBars-<version>`                                                                      |
| Release type   | Release                                                                                          |
| Release option | Publish this file automatically once approved                                                    |
| Game version   | WoW Forever 1.60.1 and 1.60.2, which are `Interface` 16001 and 16002 in the add-on's `.toc` file |
| Changelog      | Copy the notes of the GitHub release, as Markdown                                                |

Until CurseForge has approved the project, archive the old file as soon as the new one is uploaded. After that, archive it only once the new file shows as Approved.

## Wago Addons

Enter the same values on [Wago Addons](https://addons.wago.io/developers), except that the release type is Stable.

## Automatic uploads

The release workflow can upload each new version to both sites. For each site, set the project ID and API key as described under [Releasing](../README.md#releasing). Without the ID, the workflow skips that site and you need to upload the file by hand. It uses the GitHub release notes as the changelog, and it doesn't change the summary, description or images.

Leave CurseForge's Automatic Packaging off, because it would upload a second file for each release. The repository has a `.pkgmeta` file in case we use it later.
