#!/usr/bin/env bash
# Super Arama'yı derler ve davranışını dener: uygulama araması, § listesi, gizlenen
# uygulamalar, önekler, dosya araması, ağ engeli; kuruluysa çalışan kopyayı
# da (tek kopya, ağ engelli, ağ bağlantısı yok, sağ ⌘ eşlemesi, boşta yük).
#
# Kutu deneme kipinde görünmez açılır; ekranda pencere belirmez. Ayarlar
# (gizlenen uygulamalar, kullanım sayıları) başta saklanır, sonda geri yüklenir
# ve değişmedikleri doğrulanır. Ağ engeli denemesi example.com'a bir istek atar.
set -uo pipefail

KOK="$(cd "$(dirname "$0")/.." && pwd)"
ETIKET=me.guer.super-arama
B="$KOK/yapi/Super Arama.app/Contents/MacOS/Super Arama"
KURAL=$(sed -n "s/^KURAL='\(.*\)'$/\1/p" "$KOK/kur.sh")
GECICI=$(mktemp -d "${TMPDIR:-/tmp}/super-arama-test.XXXXXX") || exit 1
hata=0

iyi() { printf '  \033[32m✓\033[0m %s\n' "$1"; }
kotu() { printf '  \033[31m✗\033[0m %s\n' "$1"; hata=1; }
bilgi() { printf '  · %s\n' "$1"; }
bak() { if [[ "$2" == *"$3"* ]]; then iyi "$1"; else kotu "$1 (beklenen: $3; çıkan: ${2:-boş})"; fi; }
yok() { if [[ "$2" != *"$3"* ]]; then iyi "$1"; else kotu "$1 (çıkmaması gereken: $3)"; fi; }
# Kutuya yazar, görünmez kutunun satırlarını döndürür ("sonuc …", "durum …", "baslik …").
kutu() { "$B" --goster "$1" --resim "$GECICI/k.png" 2>/dev/null | sed 1d; }

echo "Derleme"
if "$KOK/derle.sh" >"$GECICI/derle.log" 2>&1; then iyi "derlendi"; else kotu "derlenemedi"; cat "$GECICI/derle.log"; exit 1; fi

# Ayarları sakla; deneme sırasında değişebilir.
defaults export "$ETIKET" "$GECICI/ayarlar-once.plist" 2>/dev/null || true
defaults delete "$ETIKET" gizliUygulamalar 2>/dev/null || true

echo "Uygulama araması"
bak "settings → System Settings" "$("$B" --ara settings)" "/System/Applications/System Settings.app"
bak "safari (gizli işaretli bağlantı) → Safari" "$("$B" --ara safari)" "/Applications/Safari.app"
bak "fin → Finder (CoreServices)" "$("$B" --ara fin)" "Finder.app"
bak "iki kelime: system set" "$("$B" --ara system set)" "System Settings.app"
bak "bulunmayan: xyzqq → Bulunamadı" "$(kutu xyzqq)" "durum Bulunamadı"
sayi=$(kutu "§" | grep -c '^sonuc')
if (( sayi > 20 )); then iyi "§ tüm uygulamaları listeler ($sayi)"; else kotu "§ listesi kısa ($sayi)"; fi
bak "§term süzer" "$(kutu "§term")" "sonuc Terminal"

echo "Gizlenen uygulamalar"
defaults write "$ETIKET" gizliUygulamalar -array "/System/Applications/Utilities/Terminal.app"
yok "gizlenen aramada çıkmaz" "$("$B" --ara terminal)" "Terminal.app"
yok "gizlenen § listesinde çıkmaz" "$(kutu "§term")" "sonuc Terminal"
defaults delete "$ETIKET" gizliUygulamalar
bak "geri açılınca çıkar" "$("$B" --ara terminal)" "Terminal.app"

echo "Önekler"
bak "sg → Google" "$(kutu "sg merhaba dünya")" "https://www.google.com/search?q=merhaba%20d%C3%BCnya"
bak "sd → DuckDuckGo, & kodlanır" "$(kutu "sd a&b")" "https://duckduckgo.com/?q=a%26b"
bak "ss → Startpage" "$(kutu "ss haber")" "https://www.startpage.com/do/search?q=haber"
bak "sb → Brave Search, + # kodlanır" "$(kutu "sb c++ #1")" "https://search.brave.com/search?q=c%2B%2B%20%231"
yok "cg kaldırıldı" "$(kutu "cg merhaba")" "chatgpt"
if [[ -n "$("$B" --ara freetube)" ]]; then
    bak "yt → FreeTube'un kendi adresi" "$(kutu "yt zsuat")" "freetube://https://www.youtube.com/results?search_query=zsuat -> FreeTube.app"
else
    bak "yt, FreeTube yokken" "$(kutu "yt zsuat")" "FreeTube kurulu değil"
fi
bak "önekten sonra boşluk yoksa uygulama araması" "$(kutu "sg")" "durum Bulunamadı"

echo "Işıltı"
# Hareketi Azalt açıksa ışıltı dönmez, yalnızca belirir.
if [[ "$(defaults read com.apple.universalaccess reduceMotion 2>/dev/null)" == 1 ]]; then
    isilti="isilti sabit"
    bilgi "Hareketi Azalt açık"
else
    isilti="isilti donuyor"
fi
bak "açılınca kenar ışıldar" "$(kutu ayar)" "$isilti"
bak "pencere kutudan her yanda pay kadar büyük" "$(kutu ayar)" "$isilti pay 44 kutu 600x"
defaults write "$ETIKET" isilti -bool false
bak "ayarlardan kapatılınca ışıldamaz" "$(kutu ayar)" "isilti kapali"
defaults delete "$ETIKET" isilti

echo "Kurulum hedefi (kur.sh, dokunmadan)"
kuru() { SUPER_ARAMA_KURU=1 SUPER_ARAMA_KAYNAK="$1" bash "$KOK/kur.sh"; }
bak "/Applications'taki paket (Homebrew) yerinde kurulur" "$(kuru "/Applications/Super Arama.app" | head -1)" \
    "hedef /Applications/Super Arama.app"
bak "~/Applications'taki paket yerinde kurulur" "$(kuru "$HOME/Applications/Super Arama.app" | head -1)" \
    "hedef $HOME/Applications/Super Arama.app"
bak "başka yerdeki paket ~/Applications'a kopyalanır" "$(kuru "$KOK/yapi/Super Arama.app" | head -1)" \
    "hedef $HOME/Applications/Super Arama.app"
kuru "/Applications/Super Arama.app" | sed 1d >"$GECICI/ajan.plist"
if plutil -lint "$GECICI/ajan.plist" >/dev/null; then iyi "başlatıcı plist'i geçerli"; else kotu "başlatıcı plist'i geçersiz"; fi
bak "başlatıcı uygulama varken açık tutar (PathState)" \
    "$(plutil -extract KeepAlive.PathState xml1 -o - "$GECICI/ajan.plist")" "/Applications/Super Arama.app/Contents/MacOS/Super Arama"
bak "başlatıcı ağ engeliyle başlatır" "$(plutil -extract ProgramArguments.0 raw -o - "$GECICI/ajan.plist")" "/usr/bin/sandbox-exec"

echo "Paket"
P="$KOK/yapi/Super Arama.app"
bak "evrensel ikili" "$(lipo -archs "$P/Contents/MacOS/Super Arama")" "x86_64 arm64"
bak "en düşük macOS ikilide 26.0" "$(vtool -show-build "$P/Contents/MacOS/Super Arama" 2>/dev/null | awk '/minos/{print $2}' | sort -u | tr '\n' ' ')" "26.0"
bak "Info.plist sürümü" "$(plutil -extract CFBundleShortVersionString raw -o - "$P/Contents/Info.plist")" "2.0.1"
bak "simge adı (katmanlı simge, macOS 26+)" "$(plutil -extract CFBundleIconName raw -o - "$P/Contents/Info.plist")" "AppIcon"
bak "Assets.car'da AppIcon var" \
    "$(xcrun assetutil --info "$P/Contents/Resources/Assets.car" 2>/dev/null | grep -c '"Name" : "AppIcon"' | awk '{print ($1>0)?"var":"yok"}')" "var"
bak "eski sistemler için AppIcon.icns" "$([[ -s "$P/Contents/Resources/AppIcon.icns" ]] && echo var || echo yok)" "var"
bak "Info.plist en düşük macOS" "$(plutil -extract LSMinimumSystemVersion raw -o - "$P/Contents/Info.plist")" "26.0"
if codesign --verify --strict "$P" 2>/dev/null; then iyi "imza geçerli"; else kotu "imza geçersiz"; fi

echo "Dosya araması"
if mdutil -s / 2>/dev/null | grep -qi "indexing enabled"; then
    # Yeni indirilen kaynak henüz dizinde olmayabilir (CI): dizinlet ve bekle.
    # Koşucuda Spotlight bazen 20 sn'den uzun gecikir: 2 dakikaya dek bekle, arada yeniden dizinlet.
    dizinde() { mdfind -name Eslem.swift 2>/dev/null | grep -q "$KOK/Kaynak/Eslem.swift"; }
    if ! dizinde; then
        mdimport "$KOK/Kaynak" 2>/dev/null
        for i in $(seq 240); do
            dizinde && break
            (( i % 20 == 0 )) && mdimport "$KOK/Kaynak/Eslem.swift" 2>/dev/null
            sleep 0.5
        done
        dizinde || bilgi "Spotlight 2 dakikada dizinlemedi"
    fi
    for _ in 1 2 3; do sonuc=$(kutu "f Eslem.swift"); [[ "$sonuc" == *"sonuc Eslem.swift"* ]] && break; sleep 2; done
    bak "f Eslem.swift (Spotlight dizini)" "$sonuc" "sonuc Eslem.swift"
    bak "f bulunmayan → Dosya bulunamadı" "$(kutu "f zzqqxxyy")" "durum Dosya bulunamadı"
    yok "~/Library gösterilmez" "$(kutu "f Preferences")" "~/Library/"
else
    bilgi "Spotlight dizini kapalı; atlandı"
fi

echo "Ağ"
if grep -rnE 'URLSession|NWConnection|import Network|CFStream|socket\(|WKWebView' "$KOK/Kaynak" >/dev/null; then
    kotu "kaynakta ağ kodu var: $(grep -rlE 'URLSession|NWConnection|import Network|CFStream|socket\(|WKWebView' "$KOK/Kaynak" | tr '\n' ' ')"
else
    iyi "kaynakta ağ kodu yok"
fi
if curl -s -o /dev/null --max-time 5 https://example.com; then
    if sandbox-exec -p "$KURAL" curl -s -o /dev/null --max-time 5 https://example.com; then
        kotu "kur.sh'teki kural ağa çıkışı engellemiyor"
    else
        iyi "kur.sh'teki kural ağa çıkışı engelliyor"
    fi
else
    bilgi "internet yok; ağ engeli denenemedi"
fi
bak "kural altında arama çalışır" "$(sandbox-exec -p "$KURAL" "$B" --ara settings)" "System Settings.app"

echo "Kurulu kopya"
if ! launchctl print "gui/$(id -u)/$ETIKET" >/dev/null 2>&1; then
    bilgi "kurulu değil (./kur.sh); atlandı"
else
    pidler=$(pgrep -f "Super Arama.app/Contents/MacOS/Super Arama$" | tr '\n' ' ')
    pid=$(launchctl print "gui/$(id -u)/$ETIKET" | awk '/^\tpid =/{print $3}')
    if [[ "$(echo $pidler)" == "$pid" ]]; then iyi "tek kopya çalışıyor ($pid)"; else kotu "kopyalar: $pidler; başlatıcınınki: ${pid:-yok}"; fi
    if lsappinfo list 2>/dev/null | grep -E "pid = $pid " | grep -q sandboxed; then iyi "ağ engeli altında"; else kotu "ağ engeli altında değil"; fi
    baglanti=$(lsof -nP -a -p "$pid" -i 2>/dev/null | tail -n +2 | wc -l | tr -d ' ')
    if [[ "$baglanti" == 0 ]]; then iyi "ağ bağlantısı yok"; else kotu "$baglanti ağ bağlantısı var"; fi
    if [[ "$(defaults read "$ETIKET" kisayol 2>/dev/null || echo sag-cmd)" == sag-cmd ]]; then
        bak "sağ ⌘ → F18 eşlemesi kurulu" "$(hidutil property --get UserKeyMapping | tr -d ' \n')" \
            "HIDKeyboardModifierMappingDst=30064771181;HIDKeyboardModifierMappingSrc=30064771303;"
    fi
    once=$(ps -o time= -p "$pid" | tr -d ' ')
    sleep 5
    sonra=$(ps -o time= -p "$pid" | tr -d ' ')
    bilgi "boşta 5 sn işlemci süresi: $once → $sonra; bellek: $(( $(ps -o rss= -p "$pid") / 1024 )) MB"
fi

# Ayarları geri yükle ve doğrula.
defaults delete "$ETIKET" >/dev/null 2>&1 || true
[[ -f "$GECICI/ayarlar-once.plist" ]] && defaults import "$ETIKET" "$GECICI/ayarlar-once.plist"
defaults export "$ETIKET" "$GECICI/ayarlar-sonra.plist" 2>/dev/null || true
echo "Ayarlar"
if cmp -s <(plutil -convert xml1 -o - "$GECICI/ayarlar-once.plist" 2>/dev/null) \
          <(plutil -convert xml1 -o - "$GECICI/ayarlar-sonra.plist" 2>/dev/null); then
    iyi "gerçek ayarlar değişmedi"
else
    kotu "ayarlar değişti"
fi

rm -rf "$GECICI"
echo
if (( hata )); then echo "BAŞARISIZ"; exit 1; else echo "Hepsi geçti."; fi
