#!/usr/bin/env bash
# Mağaza (Homebrew cask) için disk görüntüsü: yapi/Super-Arama-<sürüm>.dmg,
# içinde Super Arama.app ve Applications kısayolu.
set -euo pipefail

KOK="$(cd "$(dirname "$0")" && pwd)"
SURUM=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$KOK/Info.plist")
DMG="$KOK/yapi/Super-Arama-$SURUM.dmg"

[[ -n "${DERLEME_YOK:-}" ]] || "$KOK/derle.sh" >/dev/null
GECICI=$(mktemp -d "${TMPDIR:-/tmp}/super-arama-dmg.XXXXXX")
trap 'rm -rf "$GECICI"' EXIT
mkdir "$GECICI/Super Arama"
cp -R "$KOK/yapi/Super Arama.app" "$GECICI/Super Arama/"
ln -s /Applications "$GECICI/Super Arama/Applications"
rm -f "$DMG"
hdiutil create -quiet -volname "Super Arama" -srcfolder "$GECICI/Super Arama" -fs HFS+ -format UDZO "$DMG"
echo "$DMG"
