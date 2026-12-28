# Publishing

What to enter on [CurseForge](https://authors.curseforge.com) and [Wago Addons](https://addons.wago.io/developers).

## Project

| Field                 | Value                                                               |
| --------------------- | ------------------------------------------------------------------- |
| Name                  | Gamepad Auto Bars                                                   |
| Logo                  | [`media/logo.png`](../media/logo.png), 400x400                      |
| Main category         | Action Bars                                                         |
| Additional categories | HUDs, Miscellaneous, if available                                   |
| License               | MIT                                                                 |
| Source                | `https://github.com/andornaut/GamepadAutoBars`                      |
| Issues                | `https://github.com/andornaut/GamepadAutoBars/issues`               |
| Description           | [`add-on-page.md`](./add-on-page.md) without its title, as Markdown |
| Screenshots           | The files in [`screenshots`](../screenshots)                        |

Summary:

```text
Gamepad Auto Bars is an add-on for World of Warcraft: Forever that fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables. It also supports mapping actions to the back buttons of the Steam Controller (2026).
```

## File

Run `make package` to build the archive, or download it from the GitHub release.

| Field        | Value                                                                      |
| ------------ | -------------------------------------------------------------------------- |
| File         | `dist/GamepadAutoBars-<version>.zip`                                       |
| Display name | `GamepadAutoBars-<version>`                                                |
| Release type | Release on CurseForge, Stable on Wago                                      |
| Game version | WoW Forever 1.60.1, which is `Interface` 16001 in the add-on's `.toc` file |
| Changelog    | "First release." for the first release, then the GitHub release notes      |

Mention any changes to the Steam layout in the changelog because players copy the file themselves.

## Automatic uploads

The release workflow can upload each new version. For each site, set the project ID and API key as described under [Releasing](../README.md#releasing). Without the ID, the workflow skips that site and you need to upload the file by hand.
