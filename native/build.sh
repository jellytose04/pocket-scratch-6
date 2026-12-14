#!/bin/sh
# Build the native iOS 6 app and its .deb with Theos.
# Run this on macOS or Linux with Theos and an iOS 6.x SDK.
set -eu

cd "$(dirname "$0")"

if [ -z "${THEOS:-}" ]; then
  THEOS=/opt/theos
  export THEOS
fi

if [ ! -f "$THEOS/makefiles/common.mk" ]; then
  echo "Theos was not found. Set THEOS to your Theos folder." >&2
  echo "Example: THEOS=$HOME/theos ./build.sh" >&2
  exit 1
fi

make clean package FINALPACKAGE=1

echo
echo "Built package:"
ls -1 packages/*.deb 2>/dev/null || true
echo "Install it on the iPhone with dpkg or Filza, then run uicache."
