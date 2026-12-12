#!/usr/bin/env bash
# Super Arama'yı bu kullanıcıya kurar, açılışta başlatır ve hemen açar.
# Tekrar çalıştırmak günceller. Geri almak için: ./kaldir.sh
#
# Uygulama sandbox-exec altında çalışır: ağa çıkış (IP üzerinden her bağlantı)
# işletim sistemi tarafından engellenir. Açılan uygulamalar bundan etkilenmez,
# onları macOS kendisi başlatır.
set -euo pipefail

KOK="$(cd "$(dirname "$0")" && pwd)"
ETIKET=me.guer.super-arama
HEDEF="$HOME/Applications/Super Arama.app"
AJAN="$HOME/Library/LaunchAgents/$ETIKET.plist"
KURAL='(version 1)(allow default)(deny network* (remote ip))(deny network* (local ip))'

# Kurulacak uygulama: kurulu olmadığı bir kullanıcıda açılan uygulama kendini verir
# (SUPER_ARAMA_KAYNAK, main.swift); dağıtım paketinde (paket.sh) hazır derlenmiş
# gelir; yoksa kaynaktan derlenir.
if [[ -n "${SUPER_ARAMA_KAYNAK:-}" ]]; then
    KAYNAK="$SUPER_ARAMA_KAYNAK"
elif [[ -d "$KOK/Super Arama.app" ]]; then
    KAYNAK="$KOK/Super Arama.app"
else
    "$KOK/derle.sh" >/dev/null
    KAYNAK="$KOK/yapi/Super Arama.app"
fi

launchctl bootout "gui/$(id -u)/$ETIKET" 2>/dev/null || true
mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
# Önce yanına kopyalanır: kaynak kurulu uygulamanın kendisi olabilir.
rm -rf "$HEDEF.yeni"
cp -R "$KAYNAK" "$HEDEF.yeni"
rm -rf "$HEDEF"
mv "$HEDEF.yeni" "$HEDEF"

cat > "$AJAN" <<PLIST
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
		<string>$HEDEF/Contents/MacOS/Super Arama</string>
	</array>
	<key>EnvironmentVariables</key>
	<dict>
		<key>SUPER_ARAMA_AJAN</key>
		<string>1</string>
	</dict>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<dict>
		<key>SuccessfulExit</key>
		<false/>
	</dict>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>LimitLoadToSessionType</key>
	<string>Aqua</string>
</dict>
</plist>
PLIST

launchctl bootstrap "gui/$(id -u)" "$AJAN"

kisayol=$(defaults read "$ETIKET" kisayol 2>/dev/null || echo "sag-cmd")
echo "Kuruldu: $HEDEF"
if [[ "$kisayol" == sag-cmd ]]; then
    echo "Açmak için: sağ ⌘ tuşuna basıp bırakın (sağ ⌘ artık ⌘ gibi davranmaz; sol ⌘ aynı)"
else
    echo "Açmak için: $kisayol"
fi
