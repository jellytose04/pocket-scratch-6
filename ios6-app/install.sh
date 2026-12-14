#!/bin/sh
# Build the Theos app and install it on a jailbroken iOS 6 device over SSH.
# Usage: ./install.sh 192.168.1.42
set -eu

DEVICE=${1:-}
if [ -z "$DEVICE" ]; then
  echo "Usage: $0 <device-ip-or-hostname>" >&2
  echo "Example: $0 192.168.1.42" >&2
  exit 1
fi

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$SCRIPT_DIR"

if [ -z "${THEOS:-}" ]; then
  THEOS=/opt/theos
  export THEOS
fi

if [ ! -f "$THEOS/makefiles/common.mk" ]; then
  echo "Theos was not found. Set THEOS to your Theos folder." >&2
  exit 1
fi

make clean stage

APP="$SCRIPT_DIR/.theos/_/Applications/PocketScratch6.app"
if [ ! -d "$APP" ]; then
  echo "Build did not produce $APP" >&2
  exit 1
fi

"$SCRIPT_DIR/copy-web-assets.sh" "$APP"

echo "Installing to $DEVICE (enter the root password if asked)..."
scp -r "$APP" "root@$DEVICE:/Applications/"
ssh "root@$DEVICE" "chown -R mobile:mobile /Applications/PocketScratch6.app; chmod 755 /Applications/PocketScratch6.app/PocketScratch6; (uicache >/dev/null 2>&1 || killall SpringBoard) || true"

echo "Installed. If the icon is not on the home screen yet, wait a moment or reboot."
