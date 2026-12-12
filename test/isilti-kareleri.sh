#!/usr/bin/env bash
# Kutuyu ekranda gerçekten açar ve ışıltıdan kareler çeker (açık ve koyu görünüm):
# <klasör>/acik-0.15.png … Yalnızca CI'da ya da ekran başında kimse yokken çalıştırın.
set -uo pipefail

KOK="$(cd "$(dirname "$0")/.." && pwd)"
HEDEF="${1:-$KOK/yapi/kareler}"
B="$KOK/yapi/Super Arama.app/Contents/MacOS/Super Arama"
mkdir -p "$HEDEF"

gorunum() { osascript -e "tell application \"System Events\" to tell appearance preferences to set dark mode to $1" 2>/dev/null; }

for kip in acik koyu; do
    if [[ $kip == koyu ]]; then gorunum true || { echo "koyu görünüme geçilemedi; atlandı"; break; }; fi
    "$B" --goster "settings" &
    pid=$!
    onceki=0
    for an in 0.15 0.5 0.9 1.6 3.0; do
        sleep "$(echo "$an - $onceki" | bc)"
        onceki=$an
        screencapture -x "$HEDEF/$kip-$an.png"
    done
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    sleep 0.5
done
gorunum false || true
"$B" --eslemeyi-kaldir # --goster sağ ⌘ eşlemesini kurmuştu
ls "$HEDEF"
