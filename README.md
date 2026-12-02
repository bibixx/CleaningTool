# Cleaning Tool

Inspired by [KeyboardCleanTool](https://folivora.ai/keyboardcleantool/) by Folivora, the makers of BetterTouchTool. This is an independent remake with one addition: full-screen white and black screens for cleaning the display.

A small macOS app that locks your keyboard so you can wipe it without typing anything, and fills your screens with a solid colour so you can see dust and smudges while you clean them.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshot-dark.png">
    <img src="docs/screenshot-light.png" alt="Cleaning Tool window" width="480">
  </picture>
</p>

## Features

- **Keyboard lock**: blocks every key, including modifiers, Fn, and the media, volume and brightness keys, until you click the button again. The mouse and trackpad keep working, so you can always unlock.
- **Lock on launch**: optionally start locked as soon as the app opens.
- **White screen / Black screen**: covers every connected display and hides the Dock, menu bar and cursor. White makes smudges visible, black makes dust visible. Click anywhere or press Esc to exit.

## Download

1. Download `CleaningTool.zip` from the [latest release](https://github.com/bibixx/CleaningTool/releases/latest) and unzip it.
2. Move `CleaningTool.app` to your Applications folder.
3. Open it. The app is signed but not notarized by Apple, so macOS blocks it the first time. Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to the message about CleaningTool.

   Alternatively, remove the quarantine flag in Terminal:

   ```sh
   xattr -dr com.apple.quarantine /Applications/CleaningTool.app
   ```

Runs on macOS 14 Sonoma or later, on Apple Silicon and Intel Macs.

## Accessibility permission

Locking the keyboard needs Accessibility access, which lets the app intercept key presses. The first time you lock the keyboard, macOS asks for it. Turn on **CleaningTool** in **System Settings → Privacy & Security → Accessibility**. The screen-cleaning modes work without it.

If the switch is on but locking still doesn't work, remove the entry with the **−** button and allow access again. This happens when a different build of the app replaces the one that was approved.

## Limitations

- The power / Touch ID button is handled by the hardware and can't be blocked.
- The Caps Lock light may still toggle while the keyboard is locked.

## Building from source

Requires Xcode 26 or newer. The full Xcode is needed, not only the command line tools, because the app icon is an Icon Composer file compiled with `actool`.

```sh
./build.sh
open build/CleaningTool.app
```

`build.sh` builds a universal binary, compiles the app icon from `Resources/AppIcon.icon`, wraps both in `build/CleaningTool.app` and signs it. It uses the first Apple Development or Developer ID certificate in your keychain, so the Accessibility permission survives rebuilds. Set `SIGN_IDENTITY` to pick a specific certificate. Without a certificate it falls back to ad-hoc signing, and macOS will ask for the permission again after every rebuild.
