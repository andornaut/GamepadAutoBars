---
name: test-in-wow
description: Install Gamepad Auto Bars into World of Warcraft Forever on a Linux desktop, then drive the running game to check a change. Use when a change must be seen working in WoW, not only in the Lua tests.
---

# Test in WoW

Run `make check` first. The Lua tests use a stand-in for WoW's API, so they cannot show what WoW blocks.

## Rules

- Drive the desktop only when the user has allowed it. Stop at once if the screen is locked or the user is using it
- Never answer Yes to WoW's "Allow custom scripts" prompt, and do not use `/run`
- Never kill `Battle.net.exe`, which drops its sign-in
- Leave the game as you found it: bags and menus closed, options and console settings put back

## WoW

[`scripts/wow`](./scripts/wow) needs X11, `xdotool` and ImageMagick.

| Command                 | Effect                                                                                             |
| ----------------------- | -------------------------------------------------------------------------------------------------- |
| `install`               | Copy the add-on into the AddOns folder and compare the files. `WOW_FOREVER_DIR` overrides the path |
| `chat TEXT`             | Type a chat line, such as `/reload` or `/gab`                                                      |
| `key KEY`               | Press a key in `xdotool` syntax, such as `Escape`                                                  |
| `click X Y`, `move X Y` | Use the pointer. The click is held, because WoW misses instant ones                                |
| `shot FILE`             | Save a screenshot. Crop and shrink it before reading it                                            |
| `quit`                  | Leave the game                                                                                     |
| `launch`                | Open Battle.net                                                                                    |
| `play X Y`              | Press Play at that position, then enter the world                                                  |

1. After changing or adding Lua files, run `install`, then `chat /reload` and wait about 20 seconds. A new picture needs a restart. `install` deletes nothing, so delete files that the repository no longer has by hand
1. To start WoW, run `launch`, take a screenshot of Battle.net to find Play, then run `play`
1. Take a screenshot to find positions, since they depend on the resolution and UI scale
1. Before holding a movement key or pressing Return, check in a screenshot that the chat box is empty and not in use, because what is typed there is said aloud. In gamepad mode it can keep the focus after `chat`
1. Before clicking, check that no menu or window opened under the pointer. Escape opens the game menu when nothing else is open

Look for the popup "has been blocked from an action only available to the Blizzard UI" and for "Interface action failed because of an AddOn" in chat. Either means that the add-on tainted a protected action. The popup's first button disables the add-on, so press Ignore or enter `/reload`.

To find the cause, enter `/console taintLog 2`, repeat the action and quit WoW. Then read `_forever_/Logs/taint.log` before starting WoW again, which empties it, as `/reload` does. WoW forgets the setting on `/reload`.

To see Lua errors, enter `/console scriptErrors 1`, and `/console scriptErrors 0` when done. To print data, add a temporary `print` to the installed copy, not to the repository, then run `install` again.

Gamepad buttons can only be tested by a person holding a controller. Say so, and list what to try.
