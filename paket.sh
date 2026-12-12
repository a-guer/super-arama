#!/usr/bin/env bash
# Başka bir kullanıcıya (ya da Mac'e) kurmak için paket hazırlar:
# dagitim/Super-Arama-Kurulum.zip. İçinde hazır derlenmiş uygulama, kurma/kaldırma
# betikleri ve Finder'dan çift tıklanan Kur.command / Kaldır.command vardır;
# kuran kullanıcının Xcode araçlarına ihtiyacı yoktur.
set -euo pipefail

KOK="$(cd "$(dirname "$0")" && pwd)"
AD="Super Arama Kurulum"
HEDEF="$KOK/dagitim/$AD"

"$KOK/derle.sh" >/dev/null
rm -rf "$KOK/dagitim"
mkdir -p "$HEDEF"
cp -R "$KOK/yapi/Super Arama.app" "$HEDEF/"
cp "$KOK/kur.sh" "$KOK/kaldir.sh" "$HEDEF/"

for islem in Kur:kur.sh Kaldır:kaldir.sh; do
    cat > "$HEDEF/${islem%%:*}.command" <<KOMUT
#!/usr/bin/env bash
# Finder'da çift tıklanınca Terminal'de çalışır.
cd "\$(dirname "\$0")" && ./${islem#*:}
echo
read -r -p "Kapatmak için Enter'a basın…"
KOMUT
done
chmod +x "$HEDEF"/*.command "$HEDEF"/*.sh

cat > "$HEDEF/OKU-BENI.txt" <<'METIN'
SUPER ARAMA KURULUMU

Kurmak:   Kur.command dosyasına çift tıklayın. Terminal açılır, kurulum biter,
          Enter'a basıp kapatın. Yönetici şifresi gerekmez; yalnızca bu
          kullanıcıya kurulur (~/Applications ve ~/Library/LaunchAgents).
Kullanmak: Sağ ⌘ tuşuna basıp bırakın. Sağ ⌘ artık ⌘ gibi davranmaz, sol ⌘ aynı.
          Ayarlar için ~/Applications içindeki Super Arama'yı açın.
Kaldırmak: Kaldır.command dosyasına çift tıklayın.

Kurulumdan sonra bu klasörü silebilirsiniz.

"Açılamıyor, geliştirici doğrulanamadı" uyarısı çıkarsa paket indirilmiş ya da
AirDrop'la gelmiş demektir. Klasörü /Users/Shared üzerinden kopyalayın ya da
Terminal'de bir kez şunu çalıştırın (klasörü Terminal'e sürükleyebilirsiniz):
    xattr -dr com.apple.quarantine "<klasörün yolu>"

macOS bir "Background Items Added" bildirimi gösterebilir; Super Arama'nın
girişte başlaması içindir. System Settings > General > Login Items & Extensions
altında kapatılırsa girişte başlamaz.

Uygulama internete çıkmaz (macOS sandbox-exec ile ağ erişimi kapalıdır).
METIN

(cd "$KOK/dagitim" && ditto -c -k --norsrc --noextattr --noacl --keepParent "$AD" "Super-Arama-Kurulum.zip")
rm -rf "$HEDEF"
echo "$KOK/dagitim/Super-Arama-Kurulum.zip"
