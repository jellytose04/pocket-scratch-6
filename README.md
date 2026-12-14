# Pocket Scratch 6

Pocket Scratch 6 is a Scratch-style block studio for iOS 6. There are two builds:

- **Native iPhone 3GS app** in [`native/`](native/README.md). This is a real Objective-C/UIKit app for a jailbroken **iPhone 3GS on iOS 6.1.6**. It installs from a jailbreak `.deb`. GitHub Actions builds it with Theos and publishes **v1.0.0** to the package repo. It has **not** been installed or run on a 3GS here; see the native README for the build steps and limits.
- **Web prototype** in the project root. This is the full freeform Scratch editor that runs in iOS 6 Safari or a WebClip. It has the two visual modes and drag-and-drop blocks.

## GitHub Pages and Melder

The public site is **<https://jellytose04.github.io/pocket-scratch-6/>**. It hosts the web studio, a package page and a flat APT repository.

Add this source in Melder (or Cydia/Zebra):

```text
https://jellytose04.github.io/pocket-scratch-6/repo/
```

In Melder, tap **Sources > Edit > Add**, enter the address, then install **Pocket Scratch 6**.

The Pages site is built by GitHub Actions. The workflow takes `source.tar.gz`, builds an armv7 `.deb` with Theos and the patched iPhoneOS 9.3 SDK (deployment target 6.0), then writes the APT index to `docs/repo/`. The site is served from the `docs` folder on `main`. If the native build fails, the workflow publishes `docs/build-log.txt` and the web studio, so the site stays useful.

The source archive is used because this Windows workspace cannot compile the app. To refresh the archive after changing the native source or web app:

```sh
tar -czf source.tar.gz index.html css js icon.png native tools README.md
```

## iOS 6 IPA

The same native app is available as an IPA:

**<https://jellytose04.github.io/pocket-scratch-6/ipa/PocketScratch6-1.0.0.ipa>**

The IPA contains `Payload/PocketScratch6.app`, the armv7 executable, the icons and `Info.plist` with `MinimumOSVersion` 6.0. It is **not Apple-signed**. Install it on a jailbroken iOS 6 device with AppSync Unified and a jailbreak IPA installer. A stock iPhone rejects it because it has no Apple signature; I cannot make an Apple-signed IPA without a signing identity and provisioning profile.

## Native app (iPhone 3GS)

Source: [`native/`](native/README.md).

The native app is written in Objective-C with UIKit and Core Graphics. It does not use a web view. It has:

- A drawn stage with cat, ball, star and box sprites, speech bubbles and tap-to-click scripts.
- A native block list made for the 320x480 screen: tap a block to target it, **+ Block** to add, **(i)** to edit values, the trash to delete.
- 28 core blocks: events, motion, looks, control, variables and two sounds. C blocks use indented branches with an empty-branch **add blocks here** row.
- Two native skins:
  - **iOS 6**: glossy navigation bar, black tab bar, native segmented switch, toolbars, grouped tables, alerts and action sheets.
  - **Scratch**: flat blue header, white tab bar, dotted block background and flat coloured blocks.
- Several sprites, one shared variable set, autosave to `Documents/PocketScratch6.project`, File Sharing, native sounds.

### This is a native app, not a MobileSubstrate tweak

The request used the word "tweak". In jailbreak terms, a tweak is a library that MobileSubstrate injects into another process, such as SpringBoard. A full-screen block studio cannot be only a patch inside another app: it needs its own app and window. The native package here is a jailbreak **application** installed from a `.deb` (the same install path as a tweak). The home screen icon opens the studio. No MobileSubstrate dependency is needed.

### Build status

GitHub Actions built and published **v1.0.0** of the native package. The workflow uses a macOS runner, Theos, `ldid` and the patched iPhoneOS 9.3 SDK with a 6.0 deployment target. The package is [in the Pages repo](https://jellytose04.github.io/pocket-scratch-6/repo/) and at a [direct .deb URL](https://jellytose04.github.io/pocket-scratch-6/repo/debs/com.jellytose.pocketscratch6_1.0.0_iphoneos-arm.deb). The same workflow also publishes an [iOS 6 IPA](https://jellytose04.github.io/pocket-scratch-6/ipa/PocketScratch6-1.0.0.ipa) for jailbroken devices.

I downloaded the published `.deb` and checked it: it contains `PocketScratch6.app`, an armv7 Mach-O executable, `Info.plist` with `MinimumOSVersion` 6.0 and iPhone family 1, both icons and both launch images. Its SHA-256 matches the `Packages` index. I could **not** install it or run it on a real iPhone 3GS, so the UI and runtime on hardware are not verified. The static checks pass, but the first device run may still need fixes.

To build, on macOS or Linux with Theos and an iPhoneOS 6.1 SDK:

```sh
export THEOS=/opt/theos
cd native
./build.sh
```

Then install the resulting `.deb` on the phone with `dpkg` or Filza, and run `uicache`. The full steps, architecture notes and troubleshooting are in [`native/README.md`](native/README.md).

The native edition is a compact Scratch, not full Scratch. It has no nested reporter blocks, no freeform canvas, no lists, key hats, costumes, paint editor, broadcasts, clones or undo. The structured block list is a deliberate fit for the 3GS screen and 256 MB of memory.

## Web prototype

The root of the project is the web version. It is one self-contained web app with two complete looks:

- **iOS 6 mode** uses the look of the built-in iOS 6 apps: a glassy blue navigation bar, linen textures, glossy buttons, a segmented style switch, an iPhone tab bar, iOS-style alerts and a paper script area.
- **Scratch mode** is the plain Scratch web look: blue header, white panels, coloured category dots, flat blocks and a dotted script canvas.

It is a fan-made, independent project. It is not an official Scratch app, and it is not a jailbreak or an exploit.

### Try the web version

No build step is needed. Serve the folder over HTTP:

```sh
cd pocket-scratch-6
python -m http.server 8765
```

Open <http://127.0.0.1:8765/> on the computer. To use a phone or tablet, open `http://<your-computer-lan-ip>:8765/` on the same Wi-Fi network. In mobile Safari, **Share > Add to Home Screen** opens it without browser bars.

### Web features

- Stage with a canvas renderer, cat/ball/star/box costumes, size, direction, speech and thought bubbles.
- Any number of sprites, each with its own scripts. Add and remove them from the sprite strip.
- Blocks that drag to snap together, including C-shaped `repeat`, `forever`, `if` and `if/else` blocks, and round reporter blocks that drop into round slots.
- Tap a palette block to add it; drag a block or stack onto the palette to delete it.
- Events, motion, looks, sound, control, sensing, operators and variables; 40+ blocks in all.
- Autosave to local storage, plus a Save button, New project and project rename.
- Demo project on first launch: a cat that circles and bounces, and a ball that counts clicks with a nested `join` reporter.

### Web controls

- **Green flag** starts all `when green flag clicked` scripts. **Stop** stops all scripts.
- **Tap** a palette block to add it. **Drag** it to place it; on a narrow phone, tapping is the reliable way to add blocks.
- Drag a stack by any block. Drop it on another block to snap, or on empty space to make a new script.
- Drag a stack over the palette to delete it.
- Tap a white input to type a value. Pull down a white dropdown to choose.
- Drop a round reporter into a round or number input; drag it out to remove it.
- Tap the project name in the stage bar to rename it.
- The **+** and **-** sprite buttons add and delete sprites.

The web app stores projects under `pocketscratch6.project` in `localStorage` and the theme under `pocketscratch6.theme`. Clearing website data removes the project.

### Web wrapper (legacy)

The `ios6-app/` folder is the older jailbreak wrapper that loads the web app in a `UIWebView`. It is not the native build. See [`ios6-app/README.md`](ios6-app/README.md). For the iPhone 3GS native app, use [`native/`](native/README.md).

## Checks

Web prototype:

```sh
node tools/check-runtime.js   # 17 headless engine and save/load checks
node tools/check-es5.js       # iOS 6 syntax and CSS scan
node --check js/app.js        # repeat for the other JS files
```

Native app:

```sh
python tools/check-native.py  # structure, imports, selectors, plist, icons, Makefile
```

What was checked:

- The web engine passes repeat, direction, wait, if/else, variables, click hats, key hats and save-load sanitising tests.
- The web app was loaded in Chromium from a local server. Both themes, desktop and 390 px phone layouts, the iOS 6 Stage/Code tab bar, rename, autosave, tap-to-add, drag from the palette, delete to the palette, a reporter dropped into a `say` slot and the slot editor were exercised. There were no console or network errors.
- The native source passes the structural check. GitHub Actions compiled and packaged it. The published `.deb` was downloaded and its contents, architecture, plist and checksum were checked. It was **not installed or run on an iOS 6 device**, and Melder itself was not run here.
- The APT `Packages`, `Release`, compressed indexes, depiction page and `.deb` all return 200 on the public Pages site.
- The published IPA was downloaded and checked: it has `Payload/PocketScratch6.app`, an armv7 executable, the icons and `MinimumOSVersion` 6.0. The workflow also runs `tools/check_ipa.py` on every build, so a missing plist, wrong architecture, bad executable mode or checksum mismatch fails CI. It was **not** installed or run on a device. It is not Apple-signed, so it is only for jailbroken iOS 6 devices.
- The web app was **not** run on a real iOS 6 device either.

## Files

- `index.html`, `css/`, `js/` - web prototype
- `tools/` - web tests, the native structural check and the icon/launch-image generators
- `ios6-app/` - legacy UIWebView wrapper for the web app
- `native/` - native iPhone 3GS app source, Theos build and docs
- `source.tar.gz` - source snapshot used by the GitHub Actions build
- `.github/workflows/build.yml` - builds the `.deb` and publishes the Pages site
- `docs/` - public GitHub Pages site and APT repository output
- `icon.png` - web icon
- `README.md` - this file

## Credits

Scratch is a project of the Lifelong Kindergarten group at the MIT Media Lab. This is an independent, non-commercial fan project and is not affiliated with or endorsed by MIT or the Scratch Foundation. The name and block look are used descriptively.
