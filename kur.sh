#!/usr/bin/env bash
# Super Arama'yı bu kullanıcıya kurar, açılışta başlatır ve hemen açar.
# Tekrar çalıştırmak günceller. Geri almak için: ./kaldir.sh
#
# Uygulama sandbox-exec altında çalışır: ağa çıkış (IP üzerinden her bağlantı)
# işletim sistemi tarafından engellenir. Açılan uygulamalar bundan etkilenmez,
# onları macOS kendisi başlatır.
#
# SUPER_ARAMA_KURU=1: hiçbir şeye dokunmaz; seçilen hedefi ("hedef …") ve
# başlatıcının plist'ini yazar (test/test.sh).
set -euo pipefail

KOK="$(cd "$(dirname "$0")" && pwd)"
ETIKET=me.guer.super-arama
KOPYA="$HOME/Applications/Super Arama.app"
AJAN="$HOME/Library/LaunchAgents/$ETIKET.plist"
KURAL='(version 1)(allow default)(deny network* (remote ip))(deny network* (local ip))'

# Kurulacak uygulama: kurulu olmadığı bir kullanıcıda açılan uygulama kendini verir
# (SUPER_ARAMA_KAYNAK, main.swift); dağıtım paketinde (paket.sh) hazır derlenmiş
# gelir; yoksa kaynaktan derlenir.
if [[ -n "${SUPER_ARAMA_KAYNAK:-}" ]]; then
    KAYNAK="${SUPER_ARAMA_KAYNAK%/}"
elif [[ -d "$KOK/Super Arama.app" ]]; then
    KAYNAK="$KOK/Super Arama.app"
else
    "$KOK/derle.sh" >/dev/null
    KAYNAK="$KOK/yapi/Super Arama.app"
fi

# Bir Applications klasöründeki paket (ör. Homebrew'un /Applications'a koyduğu)
# yerinde kurulur; başka yerdeki (derleme, kurulum paketi, öteki kullanıcının
# kopyası) ~/Applications'a kopyalanır.
case "$KAYNAK" in
    /Applications/*.app | "$HOME"/Applications/*.app) HEDEF="$KAYNAK" ;;
    *) HEDEF="$KOPYA" ;;
esac
CALISTIR="$HEDEF/Contents/MacOS/Super Arama"

plist() {
    cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$ETIKET</string>
	<key>ProgramArguments</key>
	<array>
		<string>/usr/bin/sandbox-exec</string>
		<string>-p</string>
		<string>$KURAL</string>
		<string>$CALISTIR</string>
	</array>
	<key>EnvironmentVariables</key>
	<dict>
		<key>SUPER_ARAMA_AJAN</key>
		<string>1</string>
	</dict>
	<key>RunAtLoad</key>
	<true/>
	<!-- Uygulama varken hep açık. Homebrew güncellerken eski paket gider, uygulama
	     çıkar (main.swift, PaketGozcusu); yeni paket gelince launchd yeni sürümü başlatır.
	     Uygulama kaldırılınca bir daha başlamaz. -->
	<key>KeepAlive</key>
	<dict>
		<key>PathState</key>
		<dict>
			<key>$CALISTIR</key>
			<true/>
		</dict>
	</dict>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>LimitLoadToSessionType</key>
	<string>Aqua</string>
</dict>
</plist>
PLIST
}

if [[ -n "${SUPER_ARAMA_KURU:-}" ]]; then
    echo "hedef $HEDEF"
    plist
    exit 0
fi

launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null || true
mkdir -p "$HOME/Library/LaunchAgents"
if [[ "$HEDEF" == "$KOPYA" ]]; then
    mkdir -p "$HOME/Applications"
    # Önce yanına kopyalanır: kaynak kurulu uygulamanın kendisi olabilir.
    rm -rf "$HEDEF.yeni"
    cp -R "$KAYNAK" "$HEDEF.yeni"
    rm -rf "$HEDEF"
    mv "$HEDEF.yeni" "$HEDEF"
elif [[ -d "$KOPYA" && "$(defaults read "$KOPYA/Contents/Info" CFBundleIdentifier 2>/dev/null)" == "$ETIKET" ]]; then
    # Yerinde kurulumda eski ~/Applications kopyası kalkar: aramada iki kez çıkmasın.
    rm -rf "$KOPYA"
fi
# İndirilen paketin karantina işareti: imzası Apple'dan değil, macOS açmayı reddeder.
xattr -dr com.apple.quarantine "$HEDEF" 2>/dev/null || true

# LaunchServices kaydını tazele: eski sürümden kalan kayıt yenisini açtırmayabilir.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
    -f "$HEDEF" 2>/dev/null || true

plist > "$AJAN"
launchctl bootstrap "gui/$(id -u)" "$AJAN"

kisayol=$(defaults read "$ETIKET" kisayol 2>/dev/null || echo "sag-cmd")
echo "Kuruldu: $HEDEF"
if [[ "$kisayol" == sag-cmd ]]; then
    echo "Açmak için: sağ ⌘ tuşuna basıp bırakın (sağ ⌘ artık ⌘ gibi davranmaz; sol ⌘ aynı)"
else
    echo "Açmak için: $kisayol"
fi
