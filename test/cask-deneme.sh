#!/usr/bin/env bash
# Homebrew cask'ını uçtan uca dener (Keceli Mağaza'nın ürettiği cask'la aynı biçim):
# kur, kullanıcı bir kez açar → sormadan kurulur, ağ engelli başlatıcı çalışır;
# yükselt → eski sürüm çıkar, yenisi kendiliğinden başlar; kaldır → durur, sağ ⌘ geri gelir.
# /Applications'a kurar ve oturumun başlatıcılarını değiştirir: yalnızca CI'da çalıştırın.
# Kullanım: test/cask-deneme.sh yapi/Super-Arama-2.0.0.dmg
set -uo pipefail

DMG="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
ETIKET=me.guer.super-arama
APP="/Applications/Super Arama.app"
ALAN="gui/$(id -u)"
TAP=deneme/yerel
GECICI=$(mktemp -d "${TMPDIR:-/tmp}/super-arama-cask.XXXXXX")
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1
hata=0

iyi() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
kotu() { printf '  \033[31m✗\033[0m %s\n' "$1"; hata=1; }
# bekle <saniye> <komut…>: komut başarılı olana kadar dener.
bekle() { local s=$1; shift; for ((i = 0; i < s * 2; i++)); do "$@" && return 0; sleep 0.5; done; return 1; }
calisan_pid() { launchctl print "$ALAN/$ETIKET" 2>/dev/null | awk '/^\tpid =/{print $3}'; }
calisiyor() { [[ -n "$(calisan_pid)" ]]; }
durdu() { [[ -z "$(calisan_pid)" ]]; }
eslem_var() { hidutil property --get UserKeyMapping | tr -d ' \n' | grep -q "HIDKeyboardModifierMappingSrc=30064771303"; }
eslem_yok() { ! eslem_var; }

cask_yaz() { # <dmg> <sürüm>
    cat <<CASK
cask "super-arama" do
  version "$2"
  sha256 "$(shasum -a 256 "$1" | cut -d' ' -f1)"

  url "file://$1"
  name "Super Arama"
  desc "Sağ Command ile açılan uygulama ve dosya arama kutusu"
  homepage "https://github.com/a-guer/super-arama"

  depends_on macos: :tahoe

  app "Super Arama.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:           ["-dr", "com.apple.quarantine", "{{appdir}}/Super Arama.app"],
        writable_paths: ["Super Arama.app"],
        writable_base:  :appdir
  end

  caveats "Kurulumu bitirmek için Super Arama'yı bir kez açın: open -a 'Super Arama'"

  zap trash: [
    "~/Library/LaunchAgents/me.guer.super-arama.plist",
    "~/Library/Preferences/me.guer.super-arama.plist",
  ]
end
CASK
}

echo "Hazırlık"
brew --version | head -1
brew tap-new --no-git "$TAP" >/dev/null 2>&1 || true
TAPDIR=$(brew --repository "$TAP")
mkdir -p "$TAPDIR/Casks"
brew trust "$TAP" >/dev/null 2>&1 || true
cask_yaz "$DMG" 2.0.0 >"$TAPDIR/Casks/super-arama.rb"
hidutil property --set '{"UserKeyMapping":[]}' >/dev/null # önceki denemelerden kalan eşleme
# Kurulunca çıkan "kuruldu" kutusu (NSAlert) CI'da kimse basmadığı için açık kalır.
kuruldu_kutusunu_kapat() { pgrep -f "Super Arama.app/Contents/MacOS/Super Arama$" | while read -r p; do
    [[ "$p" != "$(calisan_pid)" ]] && kill "$p"; done; true; }

echo "Kur"
if brew install --cask "$TAP/super-arama"; then iyi "brew install"; else kotu "brew install başarısız"; fi
[[ -d "$APP" ]] && iyi "uygulama /Applications'ta" || kotu "uygulama /Applications'ta yok"
if xattr -p com.apple.quarantine "$APP" >/dev/null 2>&1; then kotu "karantina işareti duruyor"; else iyi "karantina yok"; fi
brew info --cask "$TAP/super-arama" | grep -q "bir kez açın" && iyi "kurulum notu gösterilir" || kotu "kurulum notu yok"
# Kullanıcı ilk kez açar (Spotlight / Finder): LaunchServices'le, sorusuz kurulmalı.
if open "$APP"; then iyi "LaunchServices açtı"; else kotu "LaunchServices açmadı"; fi
if bekle 30 calisiyor; then iyi "başlatıcı çalışıyor (pid $(calisan_pid))"; else kotu "başlatıcı çalışmıyor (ilk kurulum olmadı)"; fi
ilk=$(calisan_pid)
komut=$(ps -o command= -p "${ilk:-0}" 2>/dev/null)
[[ "$komut" == "$APP/Contents/MacOS/Super Arama"* ]] && iyi "yerinde kurulu: $komut" || kotu "çalışan komut: ${komut:-yok}"
plutil -extract KeepAlive.PathState xml1 -o - "$HOME/Library/LaunchAgents/$ETIKET.plist" 2>/dev/null | grep -q "$APP" &&
    iyi "başlatıcı PathState ile" || kotu "başlatıcı PathState'siz"
if bekle 10 eslem_var; then iyi "sağ ⌘ → F18"; else kotu "sağ ⌘ eşlemesi yok"; fi
[[ ! -d "$HOME/Applications/Super Arama.app" ]] && iyi "~/Applications'ta ikinci kopya yok" || kotu "~/Applications'ta kopya var"
kuruldu_kutusunu_kapat

echo "Yükselt"
mkdir -p "$GECICI/v2/Super Arama"
cp -R "$APP" "$GECICI/v2/Super Arama/"
echo 2.0.1 >"$GECICI/v2/Super Arama/surum.txt" # içerik farklı olsun, sha256 değişsin
hdiutil create -quiet -volname "Super Arama" -srcfolder "$GECICI/v2/Super Arama" -fs HFS+ -format UDZO "$GECICI/Super-Arama-2.0.1.dmg"
cask_yaz "$GECICI/Super-Arama-2.0.1.dmg" 2.0.1 >"$TAPDIR/Casks/super-arama.rb"
if brew upgrade --cask "$TAP/super-arama"; then iyi "brew upgrade"; else kotu "brew upgrade başarısız"; fi
yeni_basladi() { local p; p=$(calisan_pid); [[ -n "$p" && "$p" != "$ilk" ]]; }
if bekle 30 yeni_basladi; then iyi "eski sürüm çıktı, yenisi başladı (pid $ilk → $(calisan_pid))"; else kotu "yükseltmeden sonra çalışan: $(calisan_pid) (önce $ilk)"; fi
komut=$(ps -o command= -p "$(calisan_pid)" 2>/dev/null)
[[ "$komut" == "$APP/Contents/MacOS/Super Arama"* ]] && iyi "yeni sürüm yerinde çalışıyor" || kotu "çalışan komut: ${komut:-yok}"
if bekle 10 eslem_var; then iyi "sağ ⌘ → F18 yükseltmeden sonra da"; else kotu "yükseltmeden sonra eşleme yok"; fi

echo "Kaldır"
if brew uninstall --cask --zap "$TAP/super-arama"; then iyi "brew uninstall --zap"; else kotu "brew uninstall başarısız"; fi
[[ ! -d "$APP" ]] && iyi "uygulama silindi" || kotu "uygulama duruyor"
if bekle 15 durdu; then iyi "başlatıcı durdu"; else kotu "hâlâ çalışıyor: $(calisan_pid)"; fi
if bekle 10 eslem_yok; then iyi "sağ ⌘ yine ⌘"; else kotu "sağ ⌘ eşlemesi kaldı"; fi
[[ ! -f "$HOME/Library/LaunchAgents/$ETIKET.plist" ]] && iyi "zap başlatıcıyı sildi" || kotu "başlatıcı plist'i kaldı"

rm -rf "$GECICI"
echo
if ((hata)); then echo "BAŞARISIZ"; exit 1; else echo "Hepsi geçti."; fi
