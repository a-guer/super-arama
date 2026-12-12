#!/usr/bin/env bash
# Super Arama'yı durdurur ve siler; sağ ⌘ yine ⌘ olur. Ayarları (kısayol,
# kullanım sayıları) da siler.
set -euo pipefail

ETIKET=me.guer.super-arama

launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null || true
# Sağ ⌘'i geri ⌘ yapar.
"$HOME/Applications/Super Arama.app/Contents/MacOS/Super Arama" --eslemeyi-kaldir 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$ETIKET.plist"
rm -rf "$HOME/Applications/Super Arama.app"
defaults delete "$ETIKET" 2>/dev/null || true

echo "Kaldırıldı."
