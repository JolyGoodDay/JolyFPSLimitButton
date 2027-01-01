# Joly FPS Limiter

Joly FPS Limiter adds a movable on-screen button that turns your FPS cap on and off. It is a standalone addon for WoW Forever / Classic-era clients, with Interface 16001.

Version 1.3.0

## Installing

1. On this GitHub page, click **Code**, then **Download ZIP**, and extract the ZIP file.
2. Copy the `JolyFPSLimiter` folder into `World of Warcraft/_forever_/Interface/AddOns`, so that the path ends in `Interface/AddOns/JolyFPSLimiter/JolyFPSLimiter.toc`.
3. Start the game, or restart it if it was already running, and make sure Joly FPS Limiter is enabled in the AddOns list.

## Using it

- **Click the button** to switch between a limited and an unlimited frame rate.
- **Drag the button** to move it. Its position is saved.
- Type `/jolyfps` or `/jolyfps config` to open the settings panel.
- Type `/jolyfps reset` to reset the button to its default position.
- Type `/jolyfps actionbar` to put the FPS toggle on your cursor, then click an action bar slot to place it there.

## Settings

The settings panel lets you:

- Turn the FPS cap on or off.
- Choose an FPS cap from 1 to 300 with the slider, the - and + buttons, or by typing a number and pressing Enter. Changing the number does not turn the cap on or off.
- Set a fallback FPS cap, which is 60 by default. It is used only when you turn the cap on and the game's FPS cap is 0 and no earlier cap is remembered.
- Show or hide the on-screen button. If you hide it, type `/jolyfps` to open the settings again.
- Reset the button position.
- Set or clear a hotkey.
- Pick up the FPS toggle to place it on an action bar.
- Show or hide live FPS on the action bar button.

## Action bar

1. Type `/jolyfps` and click **Put on action bar**, or type `/jolyfps actionbar`.
2. Close the settings if needed and click an empty action bar slot.
3. To use a key, bind that action bar slot in the game's Key Bindings menu.

This creates a character macro. Using it again picks up the same macro instead of creating another one. It works even when the on-screen FPS button is hidden, and your existing FPS hotkey still works.

The action bar button shows your current FPS, for example `60`. This text is updated about every two seconds, only when the FPS changes and only outside combat. Uncheck **Show live FPS on the action bar button** in the settings to show `FPS Limit` instead. The option is on by default.

Both the on-screen button and the action bar button use these built-in icons:

- **Limited:** `Interface\Icons\INV_Misc_PocketWatch_01` (a pocket watch).
- **Unlimited:** `Interface\Icons\Ability_Rogue_Sprint` (a running boot).

The action bar can only be updated outside combat. If you switch the FPS cap during combat, its icon and FPS text catch up when combat ends.

## What's new in 1.3.0

- Added the action bar button, limited and unlimited icons, and optional live FPS text.

## Hotkey

No hotkey is set by default. To choose one:

1. Type `/jolyfps` or `/jolyfps config`, or open Game Menu > Options > AddOns > Joly FPS Limiter.
2. Under **Hotkey**, click **Set hotkey**.
3. Press the key you want. Hold Alt, Ctrl or Shift at the same time to use a combination.

The hotkey does the same thing as clicking the on-screen FPS button and works even when that button is hidden. Escape cancels while choosing a key, and **Clear** removes the hotkey.

If the key is already used by another action, the panel shows that action. Click **Replace** to use the key for the FPS limiter, or **Cancel** to keep the existing binding. Hotkeys can't be changed during combat.

You can also set **Toggle FPS cap** under **Joly FPS Limiter** in the game's Key Bindings menu. The addon never assigns or changes a hotkey by itself.

The settings panel can't be opened during combat. Changes take effect right away.

The addon only changes your FPS setting when you click the button or its action bar button, press your hotkey, or change a setting. Logging in doesn't change it.

## Running the tests

From the root of this repository, run:

```sh
lua5.1 tests/test_fps.lua
```

## License

[MIT License](LICENSE)
