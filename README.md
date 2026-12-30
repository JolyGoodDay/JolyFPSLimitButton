# Joly FPS Limiter

Joly FPS Limiter adds a movable on-screen button that turns your FPS cap on and off. It is a standalone addon for WoW Forever / Classic-era clients, with Interface 16001.

## Installing

1. On this GitHub page, click **Code**, then **Download ZIP**, and extract the ZIP file.
2. Copy the `JolyFPSLimiter` folder into `World of Warcraft/_forever_/Interface/AddOns`, so that the path ends in `Interface/AddOns/JolyFPSLimiter/JolyFPSLimiter.toc`.
3. Start the game, or restart it if it was already running, and make sure Joly FPS Limiter is enabled in the AddOns list.

## Using it

- **Click the button** to switch between a limited and an unlimited frame rate.
- **Drag the button** to move it. Its position is saved.
- Type `/jolyfps` or `/jolyfps config` to open the settings panel.
- Type `/jolyfps reset` to reset the button to its default position.

## Settings

The settings panel lets you:

- Turn the FPS cap on or off.
- Choose an FPS cap from 1 to 300 with the slider, the - and + buttons, or by typing a number and pressing Enter. Changing the number does not turn the cap on or off.
- Set a fallback FPS cap, which is 60 by default. It is used only when you turn the cap on and the game's FPS cap is 0 and no earlier cap is remembered.
- Show or hide the on-screen button. If you hide it, type `/jolyfps` to open the settings again.
- Reset the button position.

The settings panel can't be opened during combat. Changes take effect right away.

The addon only changes your FPS setting when you click the button or change a setting. Logging in doesn't change it.

## Running the tests

From the root of this repository, run:

```sh
lua5.1 tests/test_fps.lua
```

## License

[MIT License](LICENSE)
