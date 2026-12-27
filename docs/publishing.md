# Publishing

What to enter on [CurseForge](https://authors.curseforge.com) and [Wago Addons](https://addons.wago.io/developers).

## Project

| Field                 | Value                                                             |
| --------------------- | ----------------------------------------------------------------- |
| Name                  | Gamepad Auto Bars                                                 |
| Logo                  | [`media/logo.png`](../media/logo.png), 400x400                    |
| Main category         | Action Bars                                                       |
| Additional categories | HUDs, Miscellaneous, where the site has them                      |
| License               | MIT                                                               |
| Source                | `https://github.com/andornaut/GamepadAutoBars`                    |
| Issues                | `https://github.com/andornaut/GamepadAutoBars/issues`             |
| Description           | [`addon-page.md`](./addon-page.md) without its title, as Markdown |
| Screenshots           | The files in [`screenshots`](../screenshots)                      |

Summary:

```text
Fills WoW Forever's gamepad bars from your action bars, class abilities, trade skills and consumables. Works with any controller, with optional support for the 2026 Steam Controller.
```

## File

Run `make package` to build the archive, or download it from the GitHub release.

| Field        | Value                                                                     |
| ------------ | ------------------------------------------------------------------------- |
| File         | `dist/GamepadAutoBars-<version>.zip`                                      |
| Display name | `GamepadAutoBars-<version>`                                               |
| Release type | Release on CurseForge, Stable on Wago                                     |
| Game version | WoW Forever 1.60.1, which is `Interface` 16001 in the addon's `.toc` file |
| Changelog    | "First release." for the first one, then the notes of the GitHub release  |

Say in the changelog when the Steam layout changed, because players copy it themselves.

## Automatic uploads

The release workflow can upload each new version. This needs the project's ID and an API key from the site, set as described under [Releasing](../README.md#releasing). Without the ID, the workflow skips that site, and you upload the file by hand.
