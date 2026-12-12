#!/usr/bin/env bash
# Super Arama'yı durdurur ve siler; sağ ⌘ yine ⌘ olur. Ayarları (kısayol,
# kullanım sayıları) da siler. Homebrew'la kurulduysa uygulamayı Homebrew siler:
#   brew uninstall --cask --zap super-arama
set -euo pipefail

ETIKET=me.guer.super-arama
AJAN="$HOME/Library/LaunchAgents/$ETIKET.plist"

# Kurulu uygulamanın yeri başlatıcıda yazılı (yerinde ya da ~/Applications'ta kurulmuş olabilir).
CALISTIR=$(/usr/libexec/PlistBuddy -c "Print :ProgramArguments:3" "$AJAN" 2>/dev/null ||
    echo "$HOME/Applications/Super Arama.app/Contents/MacOS/Super Arama")
HEDEF="${CALISTIR%/Contents/MacOS/Super Arama}"

launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null || true
# Sağ ⌘'i geri ⌘ yapar.
"$CALISTIR" --eslemeyi-kaldir 2>/dev/null || true
rm -f "$AJAN"
if [[ "$HEDEF" == /Applications/* ]] && command -v brew >/dev/null && brew list --cask super-arama >/dev/null 2>&1; then
    echo "Uygulamayı Homebrew kurmuş; silmek için: brew uninstall --cask --zap super-arama"
else
    rm -rf "$HEDEF"
fi
defaults delete "$ETIKET" 2>/dev/null || true

echo "Kaldırıldı."
