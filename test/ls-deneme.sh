#!/usr/bin/env bash
# Uygulamayı Finder/Spotlight gibi LaunchServices'le açar (ayarlar bu yoldan gelir).
# macOS uygulamayı uyumsuz bulursa ("You can't use this version of the application…")
# open hata verir (-10825). Uygulama --ara ile açılır, sonucu yazıp çıkar; çıktısı
# da denetlenir. Kullanım: test/ls-deneme.sh [<uygulama.app>]   (varsayılan yapi/)
set -uo pipefail

KOK="$(cd "$(dirname "$0")/.." && pwd)"
KAYNAK="${1:-$KOK/yapi/Super Arama.app}"
GECICI=$(mktemp -d "${TMPDIR:-/tmp}/super-arama-ls.XXXXXX")
trap 'rm -rf "$GECICI"' EXIT
cp -R "$KAYNAK" "$GECICI/"
APP="$GECICI/$(basename "$KAYNAK")"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSREGISTER" -f "$APP" 2>/dev/null || true

echo "LaunchServices: $(basename "$KAYNAK") ($(plutil -extract CFBundleShortVersionString raw -o - "$APP/Contents/Info.plist" 2>/dev/null))"
vtool -show-build "$APP/Contents/MacOS/"* 2>/dev/null | grep -E "minos|sdk|architecture" | sed 's/^/  · /'
cikti="$GECICI/cikti.txt"
: >"$cikti"
# -W kullanılmaz: uygulama --ara ile hemen çıkar, open beklemeye yetişemeyebilir.
if hata=$(open -n --stdout "$cikti" --stderr "$cikti" "$APP" --args --ara settings 2>&1); then
    for _ in $(seq 40); do grep -q "System Settings.app" "$cikti" && break; sleep 0.25; done
    if grep -q "System Settings.app" "$cikti"; then
        printf '  \033[32m✓\033[0m %s\n' "LaunchServices açtı, uygulama çalıştı"
        exit 0
    fi
    printf '  \033[31m✗\033[0m %s\n' "açıldı ama çıktı beklenmedik: $(head -c 300 "$cikti")"
    exit 1
fi
printf '  \033[31m✗\033[0m %s\n' "LaunchServices açmadı: $hata"
exit 1
