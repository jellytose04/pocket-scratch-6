# Pocket Scratch 6 - legacy web wrapper

> This is the older UIWebView wrapper. For the native iPhone 3GS app, see [`../native/README.md`](../native/README.md).

This folder wraps the web app in a full-screen `UIWebView` app for **jailbroken iOS 6**. It does not jailbreak anything.

The wrapper is intentionally small: it creates a window, loads `index.html` from the app bundle and asks the web app to save when iOS sends the app to the background.

## Requirements

- A jailbroken iOS 6 device with **OpenSSH** installed. The scripts use `root` over SSH; change the default root password first.
- A build machine with **Theos** and a legacy **iOS 6.x SDK**. The app is 32-bit (`armv7`/`armv7s`), as iOS 6 devices are.
- `ssh` and `scp` on the build machine.
- No code signing is needed for an app installed into `/Applications` on a jailbroken device.

## Build and install

From this folder:

```sh
./install.sh 192.168.1.42
```

Replace the IP with the device's address. The script does the following:

1. `make clean stage` builds the native app into `.theos/_/Applications/PocketScratch6.app`.
2. `copy-web-assets.sh` copies `index.html`, `css/`, `js/`, the icons and `icon.png` into that `.app`.
3. `scp` copies the app to `/Applications/` on the device.
4. `ssh` fixes ownership and runs `uicache` (or `killall SpringBoard` if `uicache` is not installed).

Enter the device's root password when `ssh`/`scp` asks.

### Manual install

If the quick script does not fit your setup:

```sh
make clean
make stage
./copy-web-assets.sh .theos/_/Applications/PocketScratch6.app

scp -r .theos/_/Applications/PocketScratch6.app root@192.168.1.42:/Applications/
ssh root@192.168.1.42 'chown -R mobile:mobile /Applications/PocketScratch6.app; \
  chmod 755 /Applications/PocketScratch6.app/PocketScratch6; uicache'
```

If `make stage` fails because Theos cannot find an iOS 6 SDK:

- Run `ls "$THEOS/sdks"` and use the SDK you have. The `TARGET` line in the Makefile is `iphone:clang:6.1:6.0`. Change `6.1` to your SDK version.
- A newer Xcode may not compile `armv7`. Use a legacy toolchain/SDK or an older Theos environment.
- Keep `ARCHS = armv7 armv7s`; an arm64 build will not run on iOS 6.

## Bundle layout

The app needs these files at the **top level** of `PocketScratch6.app`:

```text
PocketScratch6.app/
  PocketScratch6          (the executable)
  Info.plist
  index.html
  icon.png
  css/
  js/
  Icon.png
  Icon@2x.png
  Icon-72.png
  Icon-72@2x.png
```

`Info.plist` lives in `Resources/Info.plist` so Theos picks it up. The Makefile copies the web files into `Resources/` before staging and tries to lift them to the app root after staging. The install script copies them again, which is the reliable step if your Theos version nests the `Resources` folder.

`copy-web-assets.sh` can be run on any built `.app` folder.

## Change the bundle identifier

Before installing, replace `com.example.pocketscratch6` in `Resources/Info.plist` and `control` with your own identifier. The executable name (`PocketScratch6`) must stay the same unless you also change `APPLICATION_NAME` in the Makefile and the executable key in `Info.plist`.

## What the wrapper looks like

- The status bar is hidden. The app is full screen and the web app supplies its own top bar.
- The web UI is loaded from local files, so it works offline.
- It supports portrait and both landscape orientations on iPhone, and all four on iPad.
- Rotating the device rotates the web layout. At iPad widths the stage and script panels sit side by side; at phone widths they stack, and the iOS 6 theme adds a Stage/Code tab bar.

## Saving on the device

The web app stores projects in the UIWebView's `localStorage` for the local file origin. This normally survives relaunches. The wrapper also calls `PS.App.save(false)` when iOS backgrounds or terminates the app.

iOS may clear web storage for an app if the app data is removed or in unusual low-storage situations. There is no native database or iCloud sync. If persistence matters, use the hosted Safari/WebClip version as well, or keep a copy of the JSON project by adding an export feature later.

## Troubleshooting

- **Black screen after launch**: the web files are missing from the app bundle. Run `./copy-web-assets.sh <path to app>` again, reinstall, and relaunch.
- **App icon is blank**: `Icon*.png` must be in the app bundle's top level. Run the copy script. iOS caches the icon; run `uicache` again or reboot.
- **The app does not appear after install**: check `/Applications/PocketScratch6.app` over SSH and run `uicache`; without `uicache`, use `killall SpringBoard`.
- **The app crashes on launch**: check `syslog` over SSH, or crash logs in `/var/mobile/Library/Logs/CrashReporter`. A mismatched `CFBundleExecutable` and binary name is the usual cause.
- **No sound**: iOS may block the audio context until a direct touch. Tap the stage or a palette block, then try again.
- **Touch input feels delayed**: UIWebView touch handling on old hardware is slower than a native UIKit app. This is a web app wrapper, not a native Scratch port.

## Alternative: no jailbreak, no build

Host the folder over HTTP and open it in mobile Safari. Use **Share > Add to Home Screen** for a full-screen icon. See the main README for the one-line local server command.

## Credits

Unofficial fan project. Scratch is made by the Lifelong Kindergarten group at the MIT Media Lab. This wrapper is not affiliated with MIT or the Scratch Foundation.
