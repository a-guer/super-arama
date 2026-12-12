#!/usr/bin/env bash
# Uygulamayı derler: yapi/Super Arama.app
set -euo pipefail

KOK="$(cd "$(dirname "$0")" && pwd)"
APP="$KOK/yapi/Super Arama.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$KOK/Info.plist" "$APP/Contents/"
# Kurulu olmadığı bir kullanıcıda açılınca kendini bununla kurar (main.swift).
cp "$KOK/kur.sh" "$APP/Contents/Resources/"
# Çalışan macOS sürümünün SDK'sı; Komut Satırı Araçları'ndaki en yeni SDK derleyiciden yeni olabilir.
SDK_KOKU="$(xcrun --show-sdk-platform-path 2>/dev/null || true)/Developer/SDKs"
[[ -d "$SDK_KOKU" ]] || SDK_KOKU="$(dirname "$(xcrun --show-sdk-path)")"
SDK="$SDK_KOKU/MacOSX$(sw_vers -productVersion | cut -d. -f1).sdk"
[[ -d "$SDK" ]] || SDK="$(xcrun --show-sdk-path)"

swiftc -O -swift-version 5 -sdk "$SDK" -o "$APP/Contents/MacOS/Super Arama" "$KOK"/Kaynak/*.swift
codesign --force --sign - "$APP"
echo "$APP"
