---
name: test-in-wow
description: Install Steam Skill Mapper into World of Warcraft Forever and Steam on a Linux desktop, then drive the running game to check a change. Use when a change must be seen working in WoW or Steam, not only in the Lua tests.
---

# Test in WoW and Steam

Run `make check` first. The Lua tests use a stand-in for WoW's API, so they cannot show what WoW blocks.

## Rules

- Drive the desktop only when the user has allowed it. Stop at once if the screen is locked or the user is using it
- Never answer Yes to WoW's "Allow custom scripts" prompt, and do not use `/run`
- Never kill `Battle.net.exe`, which drops its sign-in. Never read Steam's sign-in files (`config.vdf`, `loginusers.vdf`, `local.vdf`, `ssfn*`)
- Leave the game as you found it: bags and menus closed, options and console settings put back

## WoW

[`scripts/wow`](./scripts/wow) needs X11, `xdotool` and ImageMagick.

| Command                 | Effect                                                                                            |
| ----------------------- | ------------------------------------------------------------------------------------------------- |
| `install`               | Copy the addon into the AddOns folder and compare the files. `WOW_FOREVER_DIR` overrides the path |
| `chat TEXT`             | Type a chat line, such as `/reload` or `/ssm`                                                     |
| `key KEY`               | Press a key in `xdotool` syntax, such as `shift+F12`                                              |
| `click X Y`, `move X Y` | Use the pointer. The click is held, because WoW misses instant ones                               |
| `shot FILE`             | Save a screenshot. Crop and shrink it before reading it                                           |
| `quit`                  | Leave the game                                                                                    |
| `launch`                | Open Battle.net                                                                                   |
| `play X Y`              | Press Play at that position, then enter the world                                                 |

1. After changing Lua, run `install`, then `chat /reload` and wait about 20 seconds
1. After adding a file or changing the `.toc`, run `quit`, `install`, `launch`, then `play`. Take a screenshot of Battle.net first to find Play
1. Take a screenshot to find positions, since they depend on the resolution and UI scale
1. Send the layout's keys to test buttons without a controller: `ctrl+F11` right pad, `bracketleft` A, `KP_Multiply` Y, `ctrl+F12` R4, `shift+F11` L5, `shift+F12` R5, `ctrl+shift+F12` the `...` button
1. Point at the player's own portrait to test selecting. Press Escape first, so nothing is selected

Look for the popup "has been blocked from an action only available to the Blizzard UI" and for "Interface action failed because of an AddOn" in chat. Either means that the addon tainted a protected action. The popup's first button disables the addon, so press Ignore or enter `/reload`.

To see Lua errors, enter `/console scriptErrors 1`, and `/console scriptErrors 0` when done. To print data, add a temporary `print` to the installed copy, not to the repository, then run `install` again.

## Steam

[`scripts/steam-layout`](./scripts/steam-layout) installs the layout into the Steam Flatpak, restarts Steam and prints what Steam logged about controllers. It refuses while a Steam game runs.

Pads, triggers held with a button, and haptics can only be tested by a person holding the controller. Say so, and list what to try.
