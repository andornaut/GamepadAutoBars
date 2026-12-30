# CurseForge submission

These settings follow the order of the [CurseForge submission form](https://authors.curseforge.com/#/projects/1907552). [Wago Addons](#wago-addons) uses the same text.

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

Use one line of up to 256 characters. Don't repeat the description.

```text
Fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables
```

### Description

The description below is for version 0.0.4. On CurseForge, put links to other projects at the end. Don't link to downloads hosted elsewhere.

```markdown
Gamepad Auto Bars is an add-on for World of Warcraft: Forever that fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables.

## Features

- Fills the gamepad bars from your action bars, in order and without gaps
- Finds your trade skills and class abilities such as totems, forms, stances and auras
- Picks the best potions, Healthstones, bandages, food and drink in your bags for your class and level
- Lets you choose what goes on each group of four buttons. Point to a row in the options to see what's on those buttons
- Shows your action bars in WoW's gamepad bar editor. If you move or remove an action there, your action bar changes too

## Getting started

You need a controller that works in WoW.

Install the add-on and turn on Gamepad (Alpha) mode in WoW's options. Hold RT, LT or both to see your actions.

Outside combat, type `/gab` to open the options.

## Consumables

You can choose the kind of item for each button in the options. Here are the defaults for the D-pad:

| Button         | Items                                     |
| -------------- | ----------------------------------------- |
| Left           | Healing potion                            |
| Right          | Mana potion                               |
| Top and bottom | Healthstone, energy or rage item, bandage |

If you're short of an item, the add-on tries other potions, combat items and bandages first, then food and drink, then items such as scrolls and elixirs. You can change this order too.

You get one button per type of item, such as healing potions. Scrolls, elixirs and similar items can get several. Of the items you can use, the one with the highest item level comes first. Items that only work in certain situations come last in their kind.

Type `/gab consumables` to see how the add-on classifies the consumables in your bags.

The usual healing and mana potions, Healthstones and bandages work in every language. Other consumables work best in English. In other languages, some items such as food and drink may be missing from your gamepad bars.

## More

If you have a 2026 Steam Controller, see the separate add-on [Steam Controller Companion](https://www.curseforge.com/wow/addons/steam-controller-companion).

See [GitHub](https://github.com/andornaut/GamepadAutoBars) for the full guide, source code and issue tracker.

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
| Changelog      | Copy the GitHub release notes as Markdown                                                        |

Before CurseForge approves the project, archive the old file as soon as you upload the new one. After project approval, wait until the new file is marked **Approved** before archiving the old one.

## Wago Addons

Enter the same values on [Wago Addons](https://addons.wago.io/developers), except that the release type is Stable.

## Automatic uploads

To upload releases automatically, [configure the release workflow](../README.md#releasing) for each site. If you omit a site's project ID, upload the file there by hand.

The workflow uses the GitHub release notes as the changelog. It doesn't update the summary, description or images.

Leave CurseForge's Automatic Packaging off to avoid uploading a second file for each release. The repository includes a `.pkgmeta` file in case we turn it on later.
