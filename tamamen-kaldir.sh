#!/usr/bin/env bash
# Super Arama'yı her şeyiyle kaldırır: eski (1.x, ~/Applications) ve yeni
# (Homebrew, /Applications) kurulumlar, Mac'te başka yerlerde kalmış kopyalar,
# açılışta başlatıcı, sağ ⌘ eşlemesi, ayarlar ve önbellekler.
#
#   ./tamamen-kaldir.sh        bulduklarını listeler, onay ister, kaldırır
#   ./tamamen-kaldir.sh -e     onay sormadan kaldırır
#   ./tamamen-kaldir.sh -n     yalnız listeler, hiçbir şeye dokunmaz
#
# Uygulama kopyaları silinmez, Çöp Sepeti'ne taşınır (yanlışlıkla gideni geri alınabilir);
# Homebrew kurulumunu Homebrew kaldırır.
# Başka tuş eşlemelerine (ör. Karabiner, kendi hidutil ayarınız) dokunulmaz.
set -uo pipefail

ETIKET=me.guer.super-arama
AD="Super Arama"
SAG_CMD=30064771303   # 0x7000000E7
F18=30064771181       # 0x70000006D
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

kip=sor
case "${1:-}" in
    -e) kip=evet ;;
    -n) kip=kuru ;;
    "") ;;
    *) echo "Kullanım: $0 [-e | -n]"; exit 2 ;;
esac

# hidutil çıktısını (UserKeyMapping) okur. Girdi örneği:
#   ( { HIDKeyboardModifierMappingDst = 30064771181; HIDKeyboardModifierMappingSrc = 30064771303; } )
# kalan_eslemeler: Super Arama'nınki (sağ ⌘ → F18) dışındakileri JSON dizisi olarak yazar.
# bizim_eslem_var: Super Arama'nınki varsa başarılı döner.
eslem_oku() {
    awk -v kip="$1" -v sk="$SAG_CMD" -v f18="$F18" '
        function deger(ad,   t) {
            if (!match($0, ad "[ \t]*=[ \t]*[0-9]+")) return ""
            t = substr($0, RSTART, RLENGTH); sub(/.*=[ \t]*/, "", t); return t
        }
        { t = deger("HIDKeyboardModifierMappingSrc"); if (t != "") src = t
          t = deger("HIDKeyboardModifierMappingDst"); if (t != "") dst = t }
        /}/ {
            if (src == sk && dst == f18) bizim = 1
            else if (src != "" && dst != "") {
                liste = liste (liste == "" ? "" : ",") \
                    "{\"HIDKeyboardModifierMappingSrc\":" src ",\"HIDKeyboardModifierMappingDst\":" dst "}"
            }
            src = ""; dst = ""
        }
        END { if (kip == "kalan") print "[" liste "]"; else exit !bizim }'
}
kalan_eslemeler() { hidutil property --get UserKeyMapping 2>/dev/null | eslem_oku kalan; }
bizim_eslem_var() { hidutil property --get UserKeyMapping 2>/dev/null | eslem_oku var; }
# Denemeler için: stdin'deki hidutil çıktısını işler.
if [[ -n "${SUPER_ARAMA_ESLEM_DENEME:-}" ]]; then eslem_oku "$SUPER_ARAMA_ESLEM_DENEME"; exit; fi

# --- Bul ---------------------------------------------------------------------

uygulamalar=()
ekle() {
    local yol="$1" var
    [[ -d "$yol" ]] || return 0
    case "$yol" in /Volumes/*|*/Caskroom/*|*/.Trash/*) return 0 ;; esac
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$yol/Contents/Info.plist" 2>/dev/null)" == "$ETIKET" ]] || return 0
    for var in "${uygulamalar[@]+"${uygulamalar[@]}"}"; do [[ "$var" == "$yol" ]] && return 0; done
    uygulamalar+=("$yol")
}
for yol in "/Applications/$AD.app" "$HOME/Applications/$AD.app"; do ekle "$yol"; done
while IFS= read -r yol; do ekle "$yol"; done < <(
    mdfind "kMDItemCFBundleIdentifier == '$ETIKET'" 2>/dev/null
    find "$HOME/Downloads" "$HOME/Desktop" "$HOME/Documents" "$HOME/Projeler" \
        -maxdepth 4 -type d -name "$AD.app" -prune 2>/dev/null)

brew_kurulu=""
if command -v brew >/dev/null 2>&1 && brew list --cask super-arama >/dev/null 2>&1; then
    brew_kurulu=1
fi

baslaticilar=()
AJAN="$HOME/Library/LaunchAgents/$ETIKET.plist"
[[ -f "$AJAN" ]] && baslaticilar+=("$AJAN")
while IFS= read -r p; do
    [[ "$p" == "$AJAN" ]] || baslaticilar+=("$p")
done < <(grep -l "$AD.app" "$HOME"/Library/LaunchAgents/*.plist 2>/dev/null)

# Dosyası silinmiş (ör. brew --zap sonrası) ama launchd'de hâlâ yüklü başlatıcı.
yuklu=""
launchctl print "gui/$(id -u)/$ETIKET" >/dev/null 2>&1 && yuklu=1

calisiyor=$(pgrep -f "$AD.app/Contents/MacOS/$AD" 2>/dev/null | tr '\n' ' ')
eslem_var=""
bizim_eslem_var && eslem_var=1

ayarlar=()
for p in "$HOME/Library/Preferences/$ETIKET.plist" \
         "$HOME/Library/Caches/$ETIKET" \
         "$HOME/Library/HTTPStorages/$ETIKET" \
         "$HOME/Library/Saved Application State/$ETIKET.savedState" \
         "$HOME/Library/Application Support/$AD"; do
    [[ -e "$p" ]] && ayarlar+=("$p")
done

# --- Göster ------------------------------------------------------------------

echo "Super Arama için bulunanlar:"
bos=1
[[ -n "$brew_kurulu" ]] && { echo "  Homebrew kurulumu: super-arama"; bos=""; }
for y in "${uygulamalar[@]+"${uygulamalar[@]}"}"; do echo "  uygulama: $y"; bos=""; done
for p in "${baslaticilar[@]+"${baslaticilar[@]}"}"; do echo "  açılışta başlatıcı: $p"; bos=""; done
[[ -n "$yuklu" ]] && { echo "  açılışta başlatıcı (launchd'de yüklü): $ETIKET"; bos=""; }
[[ -n "$calisiyor" ]] && { echo "  çalışan süreç: $calisiyor"; bos=""; }
[[ -n "$eslem_var" ]] && { echo "  tuş eşlemesi: sağ ⌘ → F18"; bos=""; }
for p in "${ayarlar[@]+"${ayarlar[@]}"}"; do echo "  ayar/önbellek: $p"; bos=""; done
if [[ -n "$bos" ]]; then echo "  hiçbir şey; Super Arama bu Mac'te yok."; exit 0; fi

[[ "$kip" == kuru ]] && exit 0
if [[ "$kip" == sor ]]; then
    yanit=""
    read -r -p "Hepsi kaldırılsın mı? [e/H] " yanit
    [[ "$yanit" == [eEyY]* ]] || { echo "Vazgeçildi."; exit 1; }
fi

# --- Kaldır ------------------------------------------------------------------

launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null
for p in "${baslaticilar[@]+"${baslaticilar[@]}"}"; do
    launchctl bootout "gui/$(id -u)" "$p" 2>/dev/null
    rm -f "$p"
done
pkill -f "$AD.app/Contents/MacOS/$AD" 2>/dev/null
sleep 1
pkill -9 -f "$AD.app/Contents/MacOS/$AD" 2>/dev/null

if [[ -n "$brew_kurulu" ]]; then
    brew uninstall --cask --zap --force super-arama || echo "UYARI: Homebrew kaldıramadı; uygulama yine de silinecek."
fi

# macOS'un kendi trash komutu (15+): Terminal'e Tam Disk Erişimi gerekmez, aynı adlılar çakışmaz.
for y in "${uygulamalar[@]+"${uygulamalar[@]}"}"; do
    [[ -d "$y" ]] || continue
    "$LSREGISTER" -u "$y" 2>/dev/null
    /usr/bin/trash "$y" 2>/dev/null || {
        echo "Çöp Sepeti'ne taşınamadı, siliniyor: $y"
        rm -rf "$y" 2>/dev/null || sudo rm -rf "$y"
    }
done

kalan=$(kalan_eslemeler)
hidutil property --set "{\"UserKeyMapping\":$kalan}" >/dev/null

defaults delete "$ETIKET" >/dev/null 2>&1
for p in "${ayarlar[@]+"${ayarlar[@]}"}"; do rm -rf "$p"; done

# --- Denetle -----------------------------------------------------------------

sorun=""
launchctl print "gui/$(id -u)/$ETIKET" >/dev/null 2>&1 && { echo "SORUN: başlatıcı hâlâ yüklü"; sorun=1; }
pgrep -f "$AD.app/Contents/MacOS/$AD" >/dev/null 2>&1 && { echo "SORUN: süreç hâlâ çalışıyor"; sorun=1; }
for y in "${uygulamalar[@]+"${uygulamalar[@]}"}"; do [[ -e "$y" ]] && { echo "SORUN: silinemedi: $y"; sorun=1; }; done
bizim_eslem_var && { echo "SORUN: sağ ⌘ eşlemesi duruyor (yeniden başlatınca gider)"; sorun=1; }
if [[ -n "$sorun" ]]; then exit 1; fi
echo "Super Arama her şeyiyle kaldırıldı. Uygulama kopyaları Çöp Sepeti'nde; sağ ⌘ yine ⌘."
