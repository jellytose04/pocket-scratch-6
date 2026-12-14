#!/bin/sh
# Put the web app files at the top of an already built PocketScratch6.app.
# Usage: ./copy-web-assets.sh /path/to/PocketScratch6.app
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
APP=${1:-}

if [ -z "$APP" ] || [ ! -d "$APP" ]; then
  echo "Usage: $0 /path/to/PocketScratch6.app" >&2
  exit 1
fi

if [ ! -f "$APP/Info.plist" ]; then
  echo "Warning: $APP/Info.plist is missing. Is this the right folder?" >&2
fi

cp -f "$ROOT/index.html" "$APP/"
cp -f "$ROOT/icon.png" "$APP/"
rm -rf "$APP/css" "$APP/js"
cp -R "$ROOT/css" "$APP/css"
cp -R "$ROOT/js" "$APP/js"

for icon in Icon.png Icon@2x.png Icon-72.png Icon-72@2x.png iTunesArtwork; do
  if [ -f "$SCRIPT_DIR/$icon" ]; then
    cp -f "$SCRIPT_DIR/$icon" "$APP/"
  fi
done

echo "Copied the web app into $APP"
