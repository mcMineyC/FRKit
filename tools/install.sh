#!/bin/sh
# Copy an appliance bundle to the Apple TV, install its main-menu icon and restart the UI.
#   tools/install.sh <ip> <path/to/Name.frappliance> [key]
# key is the bundle identifier (default com.apple.frontrow.appliance.<name>, lowercased).
# The bundle's AppIcon.png, if any, becomes the main-menu icon. The boot-guard file
# Caches/<Name>.boot is cleared, so FRKConfig's appName should equal the bundle name.
set -e
IP="$1"; BUNDLE="$2"
[ -n "$IP" ] && [ -n "$BUNDLE" ] || { echo "usage: $0 <ip> <path/to/Name.frappliance> [key]" >&2; exit 1; }
[ -d "$BUNDLE" ] || { echo "no bundle at $BUNDLE" >&2; exit 1; }
DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$(cd "$(dirname "$BUNDLE")" && pwd)"
B="$(basename "$BUNDLE")"
NAME="${B%.frappliance}"
KEY="${3:-com.apple.frontrow.appliance.$(echo "$NAME" | tr '[:upper:]' '[:lower:]')}"
DEST=/Applications/AppleTV.app/Appliances
COPYFILE_DISABLE=1 tar -C "$SRC" -cf - "$B" | sh "$DIR/atv.sh" "$IP" "
  set -e
  mkdir -p $DEST && rm -rf $DEST/$B && tar -C $DEST -xf -
  chown -R root:wheel $DEST/$B
  if [ -f $DEST/$B/AppIcon.png ]; then
    cp $DEST/$B/AppIcon.png /Applications/AppleTV.app/$KEY@720p.png
    cp $DEST/$B/AppIcon.png /Applications/AppleTV.app/$KEY@1080p.png
    mkdir -p /var/mobile/Library/Caches/AppleTV/MainMenu
    cp $DEST/$B/AppIcon.png /var/mobile/Library/Caches/AppleTV/MainMenu/$KEY@720.png
    cp $DEST/$B/AppIcon.png /var/mobile/Library/Caches/AppleTV/MainMenu/$KEY@1080.png
    chown -R mobile:mobile /var/mobile/Library/Caches/AppleTV/MainMenu
  fi
  rm -f /var/mobile/Library/Caches/$NAME.boot
  killall AppleTV 2>/dev/null || true
  echo installed
"
