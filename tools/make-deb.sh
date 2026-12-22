#!/bin/bash
# Pack a built appliance as a .deb for dpkg or apt on the Apple TV. `make deb` calls this.
#   tools/make-deb.sh <Name.frappliance> <version> <out-dir>     e.g. 1.2.0 or v1.2.0-beta1
#                                                                -> <out-dir>/<Name>_<version>.deb
# Environment, all optional:
#   DEB_PACKAGE      package id (default com.<name>, lowercased)
#   DEB_DESCRIPTION  one line (default "<Name> for the Apple TV 3")
#   DEB_MAINTAINER   default: the owner of the origin remote on GitHub, or "unknown"
#   DEB_DEPENDS      default "firmware (>= 8.0), firmware (<< 9.0)"
# The version also goes into the packaged Info.plist. Installing does the same as install.sh: the
# bundle, the main-menu icon, the boot-guard reset and a UI restart. Removing keeps settings.
# Needs macOS (PlistBuddy, ar).
set -euo pipefail
BUNDLE="${1:-}"; V="${2:-}"; V="${V#v}"; OUT="${3:-}"
[ -n "$OUT" ] || { sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 1; }
[ -f "$BUNDLE/Info.plist" ] || { echo "no appliance at $BUNDLE" >&2; exit 1; }
[[ "$V" =~ ^[0-9]+(\.[0-9]+)*(-[A-Za-z0-9.]+)?$ ]] || { echo "bad version '$V': use one like 1.2.0 or 1.2.0-beta1" >&2; exit 1; }
DEB_VERSION="${V/-/~}"                 # "~" sorts before the final release in dpkg

FOLDER="$(basename "$BUNDLE")"; NAME="${FOLDER%.frappliance}"
LOWER="$(echo "$NAME" | tr '[:upper:]' '[:lower:]')"
KEY="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$BUNDLE/Info.plist")"
OWNER="$(git -C "$(dirname "$BUNDLE")" remote get-url origin 2>/dev/null | sed -nE 's#.*github\.com[:/]([^/]+)/.*#\1#p' || true)"

W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
S="$W/root"; C="$W/control"; A="$S/Applications/AppleTV.app"; APP="$A/Appliances/$FOLDER"
mkdir -p "$C" "$A/Appliances" "$OUT"
cp -R "$BUNDLE" "$A/Appliances/"
find "$S" -name .DS_Store -delete
for k in CFBundleVersion CFBundleShortVersionString; do
  /usr/libexec/PlistBuddy -c "Set :$k ${V%%-*}" "$APP/Info.plist" 2>/dev/null ||
    /usr/libexec/PlistBuddy -c "Add :$k string ${V%%-*}" "$APP/Info.plist"
done
if [ -f "$APP/AppIcon.png" ]; then
  cp "$APP/AppIcon.png" "$A/$KEY@720p.png"
  cp "$APP/AppIcon.png" "$A/$KEY@1080p.png"
fi
find "$S" -type d -exec chmod 755 {} +
find "$S" -type f -exec chmod 644 {} +
chmod 755 "$APP/$NAME"

cat > "$C/control" <<EOF
Package: ${DEB_PACKAGE:-com.$LOWER}
Name: $NAME
Version: $DEB_VERSION
Architecture: iphoneos-arm
Section: Multimedia
Priority: optional
Maintainer: ${DEB_MAINTAINER:-${OWNER:-unknown}}
Depends: ${DEB_DEPENDS:-firmware (>= 8.0), firmware (<< 9.0)}
Installed-Size: $(du -sk "$S" | cut -f1)
Description: ${DEB_DESCRIPTION:-$NAME for the Apple TV 3}
EOF
cat > "$C/postinst" <<EOF
#!/bin/sh
# Same steps as FRKit's tools/install.sh. Runs as root on the Apple TV.
[ "\$1" = configure ] || exit 0
M=/var/mobile/Library/Caches/AppleTV/MainMenu
ICON="/Applications/AppleTV.app/Appliances/$FOLDER/AppIcon.png"
if [ -f "\$ICON" ]; then
  mkdir -p \$M && cp "\$ICON" "\$M/$KEY@720.png" && cp "\$ICON" "\$M/$KEY@1080.png" && chown -R mobile:mobile \$M
fi
rm -f "/var/mobile/Library/Caches/$NAME.boot"
killall AppleTV 2>/dev/null
exit 0
EOF
cat > "$C/postrm" <<EOF
#!/bin/sh
# Settings and accounts in /var/mobile stay.
[ "\$1" = remove ] || exit 0
rm -f "/var/mobile/Library/Caches/AppleTV/MainMenu/$KEY@720.png" "/var/mobile/Library/Caches/AppleTV/MainMenu/$KEY@1080.png"
killall AppleTV 2>/dev/null
exit 0
EOF
chmod 644 "$C/control"; chmod 755 "$C/postinst" "$C/postrm"

# A .deb is an ar archive of these three members, in this order. gzip: the box has dpkg 1.18.
pack() { COPYFILE_DISABLE=1 /usr/bin/tar --format ustar --uid 0 --gid 0 --uname root --gname wheel -C "$1" -czf "$2" .; }
pack "$C" "$W/control.tar.gz"
pack "$S" "$W/data.tar.gz"
echo 2.0 > "$W/debian-binary"
DEB="$(cd "$OUT" && pwd)/${NAME}_$V.deb"
rm -f "$DEB"
(cd "$W" && /usr/bin/ar -qcS "$DEB" debian-binary control.tar.gz data.tar.gz)
echo "built $DEB"
