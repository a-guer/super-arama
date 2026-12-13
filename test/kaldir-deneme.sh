#!/usr/bin/env bash
# tamamen-kaldir.sh'i uçtan uca dener: Homebrew kurulumu (çalışıyor), eski usul
# ~/Applications kopyası, İndirilenler'de bir kopya, başka bir tuş eşlemesi ve ayarlar
# hazırlanır; betik hepsini bulup kaldırmalı, başka eşlemeye dokunmamalı.
# /Applications'a kurar, oturumun başlatıcılarını ve tuş eşlemelerini değiştirir: yalnızca CI'da.
# Kullanım: test/kaldir-deneme.sh yapi/Super-Arama-2.0.0.dmg
set -uo pipefail

KOK="$(cd "$(dirname "$0")/.." && pwd)"
DMG="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
ETIKET=me.guer.super-arama
APP="/Applications/Super Arama.app"
ESKI="$HOME/Applications/Super Arama.app"
INEN="$HOME/Downloads/eski/Super Arama.app"
ALAN="gui/$(id -u)"
TAP=deneme/yerel
CAPS=30064771129 ESC=30064771113 # başka bir eşleme: Caps Lock → Esc (korunmalı)
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1
hata=0

iyi() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
kotu() { printf '  \033[31m✗\033[0m %s\n' "$1"; hata=1; }
bekle() { local s=$1; shift; for ((i = 0; i < s * 2; i++)); do "$@" && return 0; sleep 0.5; done; return 1; }
calisan_pid() { launchctl print "$ALAN/$ETIKET" 2>/dev/null | awk '/^\tpid =/{print $3}'; }
calisiyor() { [[ -n "$(calisan_pid)" ]]; }
eslemeler() { hidutil property --get UserKeyMapping | tr -d ' \n'; }
bizim_eslem() { eslemeler | grep -q "HIDKeyboardModifierMappingSrc=30064771303"; }
caps_eslem() { eslemeler | grep -q "HIDKeyboardModifierMappingDst=$ESC;HIDKeyboardModifierMappingSrc=$CAPS"; }
cop_sayisi() { ls "$HOME/.Trash" >/dev/null 2>&1 || return 0; find "$HOME/.Trash" -maxdepth 1 -name 'Super Arama*.app' | wc -l | tr -d ' '; }

echo "Hazırlık"
brew tap-new --no-git "$TAP" >/dev/null 2>&1 || true
TAPDIR=$(brew --repository "$TAP")
mkdir -p "$TAPDIR/Casks"
brew trust "$TAP" >/dev/null 2>&1 || true
"$KOK/test/cask-yaz.sh" "$DMG" 2.0.0 >"$TAPDIR/Casks/super-arama.rb"
hidutil property --set '{"UserKeyMapping":[]}' >/dev/null
# Önceki denemeden launchd'de kalmış olabilir; ilk açılış başlatıcıyı baştan yazsın.
launchctl bootout "$ALAN/$ETIKET" 2>/dev/null
brew install --cask "$TAP/super-arama" >/dev/null && iyi "brew install" || kotu "brew install başarısız"
open "$APP"
bekle 30 calisiyor && iyi "Homebrew kurulumu çalışıyor" || kotu "başlatıcı çalışmıyor"
[[ -f "$HOME/Library/LaunchAgents/$ETIKET.plist" ]] && iyi "başlatıcı plist'i yazıldı" || kotu "başlatıcı plist'i yok"
bekle 10 bizim_eslem && iyi "sağ ⌘ → F18" || kotu "sağ ⌘ eşlemesi yok"
# Kurulunca çıkan "kuruldu" kutusunu kapat (CI'da kimse basmaz).
pgrep -f "Super Arama.app/Contents/MacOS/Super Arama$" | while read -r p; do [[ "$p" != "$(calisan_pid)" ]] && kill "$p"; done
mkdir -p "$HOME/Applications" "$(dirname "$INEN")"
ditto "$APP" "$ESKI"; ditto "$APP" "$INEN"
# Var olan eşlemeye Caps Lock → Esc eklenir.
hidutil property --set "{\"UserKeyMapping\":[{\"HIDKeyboardModifierMappingSrc\":30064771303,\"HIDKeyboardModifierMappingDst\":30064771181},{\"HIDKeyboardModifierMappingSrc\":$CAPS,\"HIDKeyboardModifierMappingDst\":$ESC}]}" >/dev/null
caps_eslem && iyi "başka eşleme hazır" || kotu "başka eşleme kurulamadı: $(eslemeler)"
defaults write "$ETIKET" deneme -bool true
once=$(cop_sayisi)

echo "Yalnız listele (-n)"
liste=$("$KOK/tamamen-kaldir.sh" -n); kod=$?
printf '%s\n' "$liste" | sed 's/^/    /'
[[ $kod == 0 ]] && iyi "çıkış 0" || kotu "çıkış $kod"
for beklenen in "Homebrew kurulumu" "uygulama: $APP" "uygulama: $ESKI" "uygulama: $INEN" \
                "açılışta başlatıcı: $HOME/Library/LaunchAgents/$ETIKET.plist" \
                "açılışta başlatıcı (launchd'de yüklü)" "çalışan süreç" "sağ ⌘ → F18" "Preferences/$ETIKET.plist"; do
    [[ "$liste" == *"$beklenen"* ]] && iyi "listede: $beklenen" || kotu "listede yok: $beklenen"
done
calisiyor && [[ -d "$ESKI" ]] && iyi "-n hiçbir şeye dokunmadı" || kotu "-n bir şeyleri değiştirdi"

echo "Onaysız sor: 'h' cevabı vazgeçer"
echo h | "$KOK/tamamen-kaldir.sh" >/dev/null; kod=$?
[[ $kod == 1 ]] && calisiyor && iyi "vazgeçildi, dokunulmadı" || kotu "vazgeçmedi (çıkış $kod)"

echo "Kaldır (-e)"
cikti=$("$KOK/tamamen-kaldir.sh" -e 2>&1); kod=$?
printf '%s\n' "$cikti" | sed 's/^/    /'
[[ $kod == 0 ]] && iyi "çıkış 0" || kotu "çıkış $kod"
brew list --cask super-arama >/dev/null 2>&1 && kotu "Homebrew'da hâlâ kurulu" || iyi "Homebrew'dan çıktı"
for y in "$APP" "$ESKI" "$INEN"; do [[ ! -e "$y" ]] && iyi "yok: $y" || kotu "duruyor: $y"; done
if [[ -z "$once" ]]; then echo "  - Çöp Sepeti okunamıyor (Tam Disk Erişimi yok); sayım atlandı"
elif (( $(cop_sayisi) >= once + 2 )); then iyi "kopyalar Çöp Sepeti'nde ($(cop_sayisi))"
else kotu "Çöp Sepeti'nde beklenen kopya yok ($(cop_sayisi), önce $once)"; fi
[[ "$cikti" != *"taşınamadı"* ]] && iyi "trash komutu taşıdı" || kotu "trash komutu taşıyamadı"
launchctl print "$ALAN/$ETIKET" >/dev/null 2>&1 && kotu "başlatıcı yüklü" || iyi "başlatıcı kaldırıldı"
[[ ! -f "$HOME/Library/LaunchAgents/$ETIKET.plist" ]] && iyi "başlatıcı plist'i silindi" || kotu "başlatıcı plist'i duruyor"
pgrep -f "Super Arama.app/Contents/MacOS/Super Arama" >/dev/null && kotu "süreç çalışıyor" || iyi "süreç yok"
bizim_eslem && kotu "sağ ⌘ eşlemesi duruyor" || iyi "sağ ⌘ yine ⌘"
caps_eslem && iyi "başka eşleme korundu" || kotu "başka eşleme gitti: $(eslemeler)"
defaults read "$ETIKET" >/dev/null 2>&1 && kotu "ayarlar duruyor" || iyi "ayarlar silindi"

echo "İkinci kez"
cikti=$("$KOK/tamamen-kaldir.sh" -e); kod=$?
[[ $kod == 0 && "$cikti" == *"hiçbir şey"* ]] && iyi "temiz Mac'te 'hiçbir şey' der" || kotu "ikinci koşu: $kod $cikti"

hidutil property --set '{"UserKeyMapping":[]}' >/dev/null
rm -rf "$(dirname "$INEN")"
echo
if ((hata)); then echo "BAŞARISIZ"; exit 1; else echo "Hepsi geçti."; fi
