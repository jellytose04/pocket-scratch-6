# Pocket Scratch 6 - native iOS 6 app

This is the native version of Pocket Scratch 6. It is written in Objective-C with UIKit and Core Graphics. It runs directly as an app on a jailbroken **iPhone 3GS with iOS 6.1.6**. It does not use a web view.

The package is a jailbreak **app**, installed from a `.deb` like other Cydia packages. It is not a MobileSubstrate tweak. A tweak patches another app's process; a full-screen block studio needs its own app. The home screen icon opens the studio.

GitHub Actions builds this app with Theos and publishes the `.deb`. This Windows computer has no Theos, macOS or iOS 6 SDK, so I do not build it locally. The published package has **not** been installed or run on a real 3GS. See [Checks done here](#checks-done-here) for what was verified.

## What it does

- Native stage with four drawn sprites: cat, ball, star and box. Speech and thought bubbles. Tap a sprite to run its click blocks.
- Native block editor for iPhone 3GS screens (320x480). Blocks are a coloured, tappable list. Tap a block to choose where the next block goes; tap **(i)** to edit its values.
- One project with several sprites, each with its own scripts.
- 28 blocks:
  - Events: when green flag clicked, when this sprite clicked.
  - Motion: move, turn, point, go to x/y, change/set x, change/set y, bounce at the edge.
  - Looks: say, say variable, think, show, hide, set size.
  - Control: wait, repeat, forever, if, if/else, stop all, stop this script.
  - Variables: set variable, change variable.
  - Sound: beep, pop.
- Variables are shared by all sprites. Create one from **Menu** or from a variable block.
- Two looks:
  - **iOS 6** uses the real iOS 6 controls: glossy blue navigation bar, black tab bar, native segmented switch, native toolbars, grouped tables, alerts and action sheets. Content has a linen and paper look.
  - **Scratch** uses a flat Scratch web look: blue header, white tab bar, dotted script background, flat coloured blocks.
- Autosave to `Documents/PocketScratch6.project`, plus a **Save Now** item. The file is available in iTunes File Sharing.
- No network access, no account and no cloud service.

### Controls

- **Run / Stop** is at the top right on both tabs.
- **Stage / Code** is the native tab bar at the bottom.
- **iOS 6 / Scratch** is the segmented switch in the navigation bar.
- **Menu** has New Project, Rename Project, Add Sprite, Delete Sprite, New Variable, Save Now and About.
- On the stage, the **+** button adds a sprite. Tap the project name to rename it.
- In Code, tap a block to target it for the next add. Tap **+ Block** to open the native palette.
- A C block with an empty branch shows a dashed **add blocks here** row. Tap it to put blocks inside.
- To add another block below a block that is already in a branch, select that last block and add. To add after a C block at the outer level, select the C block itself.
- Tap the **(i)** on a block to change its values or delete it. The trash button deletes the selected block.
- **Repeat** and **forever** run once per frame. A loop with no wait keeps the app responsive, but long loops take time; this is intentional on the 3GS.

## Build

### Requirements

- macOS or Linux with [Theos](https://theos.dev/) and an iOS SDK that supports a 6.0 deployment target.
- The iPhoneOS 6.1 SDK is what `TARGET = iphone:clang:6.1:6.0` expects. Change the target if your SDK has another version.
- The public GitHub Actions build uses the patched **iPhoneOS 9.3 SDK** (the last SDK that accepts a 6.0 floor) with `TARGET=iphone:clang:9.3:6.0` and `ARCHS=armv7`. The workflow is in `.github/workflows/build.yml`.
- An iPhone 3GS on iOS 6.1.6 (armv7) and a jailbreak with a package manager or SSH.

### Commands

```sh
export THEOS=/opt/theos
cd native
./build.sh
```

Or run the steps yourself:

```sh
make clean
make package FINALPACKAGE=1
```

The package is `native/packages/com.jellytose.pocketscratch6_1.0.0_iphoneos-arm.deb`.

If Theos says it cannot find the SDK:

- Run `ls "$THEOS/sdks"`.
- Change `6.1` in the `TARGET` line to the SDK you have.
- Keep `ARCHS = armv7`. The 3GS does not run arm64 code, and a 64-bit package is not compatible.

### Install

Over SSH (OpenSSH must be installed on the phone):

```sh
scp packages/com.jellytose.pocketscratch6_1.0.0_iphoneos-arm.deb root@192.168.1.42:/tmp/
ssh root@192.168.1.42
# on the phone:
dpkg -i /tmp/com.jellytose.pocketscratch6_1.0.0_iphoneos-arm.deb
uicache
killall SpringBoard
```

You can also copy the `.deb` to the phone and open it in Filza, or put it in a Cydia repository. The app is installed to `/Applications/PocketScratch6.app`. No signing is needed on a jailbroken device.

The Pages site also has an [iOS 6 IPA](https://jellytose04.github.io/pocket-scratch-6/ipa/PocketScratch6-1.0.0.ipa). It is not Apple-signed. Use it only on a jailbroken iOS 6 device with AppSync and a jailbreak IPA installer.

If the icon does not appear, run `uicache` or respring. If the app opens to a black screen, check that the `.app` contains the executable, `Info.plist`, `Icon.png` and `Default.png`.

## Checks done here

On this Windows computer I could not compile Objective-C or link UIKit locally. GitHub Actions compiled and packaged it. I ran:

```sh
python tools/check-native.py
```

This checks bracket balance, `@interface`/`@implementation`/`@end` counts, local imports, custom selectors, the plist keys, the icons and launch images, and the Makefile's application/architecture/resource/ARC settings. It is a structural check, not a compiler.

I downloaded the published `.deb` and checked the archive, the armv7 Mach-O executable, `Info.plist` (`MinimumOSVersion` 6.0, iPhone family 1), the icons, the launch images and the SHA-256 in `Packages`. I did not see the app launch, draw a block or run on a 3GS. Expect to fix small layout issues on the first device run.

## Known limits

- This is a compact native Scratch, not full Scratch. No lists, key hats, costumes, paint editor, image upload, broadcasts, clones, pen, cloud variables, monitors or undo.
- Inputs are literals or variables. There are no nested reporter blocks. An `if` compares one variable with one number.
- Scripts are a structured list, not a freeform Scratch canvas. This fits the 320x480 screen. Tap-to-add and tap-to-edit are the main gestures.
- Portrait only. iPhone only. The app is built for iOS 6.0+ and the armv7 iPhone 3GS.
- The app uses system sounds 1104 and 1105. The mute switch can silence them.
- The stage is 320x240 points on the 3GS, matching the 480x360 Scratch coordinates scaled down. Sprites keep Scratch-style coordinates.
- No export button. The project archive is in the app's Documents folder and is visible with File Sharing.

## Files

- `main.m` - app delegate and entry point
- `PSStudio.*` - shared project, runtime, storage, autosave and theme state
- `PSModel.*` - project, sprite and block model, serialising and repair
- `PSBlockDefs.*` - block definitions, categories and labels
- `PSRuntime.*` - cooperative interpreter, threads, loops, variables and sound
- `PSStageView.*` - Core Graphics stage, sprites, bubbles and hit testing
- `PSStageViewController.*` - stage screen, sprite strip and stage taps
- `PSScriptsViewController.*` - native script list, rows and block actions
- `PSPaletteViewController.*` - native block palette
- `PSBlockEditorViewController.*` - input editor
- `PSMainController.*` - navigation, tabs, theme switch, run button and menu
- `PSTheme.*` - iOS 6 and Scratch styling
- `PSArt.*` - drawn sprites, icons and badges
- `Resources/` - Info.plist, icons and launch images
- `layout/DEBIAN/postinst` - refreshes the Home Screen icon cache after install
- `build.sh` - Theos build helper

## Credits

Unofficial fan project. Scratch is made by the Lifelong Kindergarten group at the MIT Media Lab. This app is not affiliated with or endorsed by MIT or the Scratch Foundation.
