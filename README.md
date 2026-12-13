# Super Arama (macOS)

`gnome-super-arama` eklentisinin arama kutusunun macOS sürümü. **Sağ ⌘** tuşuna
basıp bırakınca ekranın ortasında bir arama kutusu açılır (Spotlight gibi).
Uygulamanın kendisi internete hiç çıkmaz: işletim sistemi ağ erişimini kapatır.

| Yazılan | Ne yapar |
|---|---|
| `ayar`, `term`… | Uygulama arar (adın başı, bir kelimenin başı, adın içi; sonra kullanım sıklığı) |
| `§` | Tüm uygulamaları ada göre listeler; ardından yazılan adda süzer (`§ter`) |
| `f info.text` | Yalnızca dosya arar (Spotlight dizini), yazma durunca (300 ms) |
| `yt zsuat` | Enter FreeTube'u o YouTube aramasıyla açar |
| `sg`, `sd`, `ss`, `sb` + arama | Enter varsayılan tarayıcıda Google, DuckDuckGo, Startpage, Brave Search |

Kutu açılınca kenarı Google'ın dört rengiyle ışıldar (AI Mode kutusundaki gibi):
renkler kenarda bir tur hızla, sonra yavaşça döner; yumuşak bir hale dışarı taşar ve
nefes alır. Ayarlardan kapatılabilir; Hareketi Azalt açıksa dönmez, yalnızca belirir.

Oklar ve Tab seçer (uzun listede PageUp/PageDown), Enter ya da tıklama açar,
**⌘Enter** uygulamayı ya da dosyayı Finder'da gösterir. Escape, sağ ⌘'e yeniden
basmak ya da dışarı tıklamak kapatır. Ararken "Aranıyor…", sonuç yoksa
"Bulunamadı" yazar. Kutu tam ekran uygulamaların ve tüm masaüstlerinin üstünde
açılır; öndeki uygulama önde kalır.

**Ayarlar:** Super Arama Finder'dan (`~/Applications`) ya da Spotlight'tan
açılınca ayarlar penceresi gelir. Orada her uygulamanın bir anahtarı vardır;
kapatılan uygulamalar aramada ve `§` listesinde çıkmaz. Arama kutusundan ayarlara
girilmez; Dock'ta ve menü çubuğunda simge yoktur.

Uygulama adları sistemin dilinde görünür ve aranır (İngilizce sistemde
"System Settings"; "settings" ya da "set" bulur).

GNOME eklentisinin öteki parçaları macOS'ta zaten vardır: kendiliğinden gizlenen
menü çubuğu (System Settings → Menu Bar), ayrı alanda tam ekran, yalnızca
pencereleri gösteren Mission Control. İzleme dörtgeninde uygulama ekranını açan
sıkıştırma hareketi macOS 26'da ayrı kapatılamıyor; System Settings → Trackpad →
More Gestures → Show Desktop kapatılınca ikisi birlikte kapanır. Spotlight'ın
⌘Space kısayolu System Settings → Keyboard → Keyboard Shortcuts → Spotlight'tan
kaldırılabilir; Spotlight dizini kalmalı (`f` onu kullanır).

macOS 26 (Tahoe) ve macOS 27 (Golden Gate) ile çalışır; evrensel ikili (Apple çipi ve
Intel). Her sürüm GitHub Actions'ta macOS 27 üzerinde derlenir ve denenir
(`.github/workflows/mac.yml`).

## Kurulum ve geri alma

### Homebrew (Keceli Mağaza)

```bash
brew install --cask keceli/magaza/super-arama     # /Applications'a kurar
open -a "Super Arama"                             # bir kez: sormadan kurulur ve başlar
brew upgrade --cask super-arama                   # yeni sürüm kendiliğinden açılır
brew uninstall --cask --zap super-arama           # durdurur, sağ ⌘ yine ⌘ olur, ayarları siler
```

Homebrew'un kurulum sonrası adımları korumalı alanda koşar ve uygulama açamaz; bu yüzden
ilk açılışı kullanıcı yapar. Applications klasöründeki Super Arama ilk açılışta başlatıcıyı
(LaunchAgent) yerinde, sormadan kurar. Başlatıcı uygulama dosyası varken onu açık tutar
(`PathState`); güncellemede eski paket gidince uygulama çıkar, yeni paket gelince yeni sürüm
başlar. Eski `~/Applications` kopyası varsa kaldırılır. Her sürümün dmg'si GitHub'daki
sürüm sayfasında da durur.

### Her şeyiyle kaldırma

Nasıl kurulduğu bilinmiyorsa (eski sürüm, Homebrew, elle kopyalanmış) tek betik yeter:

```bash
curl -fsSLO https://raw.githubusercontent.com/a-guer/super-arama/main/tamamen-kaldir.sh
bash tamamen-kaldir.sh       # bulduklarını listeler, onay ister; -n yalnız listeler, -e sormaz
```

Homebrew kurulumunu, `/Applications`, `~/Applications` ve İndirilenler/Masaüstü/Belgeler'deki
kopyaları (Spotlight'ın bildikleri de), açılışta başlatıcıyı, sağ ⌘ eşlemesini, ayarları ve
önbellekleri kaldırır. Kopyalar Çöp Sepeti'ne gider; başka tuş eşlemelerine dokunulmaz.

### Kaynaktan

```bash
./kur.sh      # derler, ~/Applications'a kurar, girişte başlatır; tekrar çalıştırmak günceller
./kaldir.sh   # durdurur ve siler; sağ ⌘ yine ⌘ olur, ayarlar silinir
test/test.sh  # derler ve tüm davranışı dener (ekranda pencere açmaz)
```

Yalnızca Xcode Komut Satırı Araçları gerekir (`xcode-select --install`). Root
gerekmez.

Aynı Mac'teki başka bir kullanıcı Super Arama'yı açarsa (Spotlight bu kullanıcının
`~/Applications`'ındaki kopyayı bulur) uygulama o kullanıcıya kurulu olmadığını
söyler ve "Kur"a basılınca kendini oraya kurar (paketteki `Contents/Resources/kur.sh`).

Başka bir kullanıcıya ya da Mac'e kurmak için `./paket.sh` çalıştırın:
`dagitim/Super-Arama-Kurulum.zip` hazır derlenmiş uygulamayı ve Finder'dan çift
tıklanan `Kur.command` / `Kaldır.command`'ı içerir; kuran kullanıcıda Xcode araçları
gerekmez. Paketi `/Users/Shared` üzerinden verin; indirilen ya da AirDrop'la gelen
paketi macOS karantinaya alır (çözümü paketteki `OKU-BENI.txt`'de). Sağ ⌘ eşlemesi
büyük ihtimalle tüm kullanıcılar için ortaktır: bir kullanıcıda kaldırmak ya da
kısayolu değiştirmek, öteki kullanıcıda uygulama yeniden başlayana kadar sağ ⌘'i
yine ⌘ yapar.

Kısayolu değiştirmek için (sağ ⌘ o zaman yine ⌘ olur):

```bash
defaults write me.guer.super-arama kisayol opt+space   # cmd, opt, ctrl, shift + space
./kur.sh
```

## Dosyalar

| Dosya | İçerik |
|---|---|
| `Kaynak/main.swift` | Başlangıç, kısayol, açılış yolları, deneme seçenekleri |
| `Kaynak/Kutu.swift` | Arama kutusu: önekler, liste, klavye, açma |
| `Kaynak/Isilti.swift` | Kutunun gökkuşağı ışıltısı ve gölgesi (Core Animation) |
| `Kaynak/Arama.swift` | Uygulama dizini (sıralama, gizlenenler) ve dosya araması |
| `Kaynak/Ayarlar.swift` | Ayarlar penceresi |
| `Kaynak/Eslem.swift` | Sağ ⌘ → F18 tuş eşlemesi |
| `Info.plist`, `derle.sh` | Uygulama paketi |
| `paket.sh` | Başka kullanıcı için kurulum paketi (`dagitim/`) |
| `dmg.sh` | Mağaza için disk görüntüsü (`yapi/Super-Arama-<sürüm>.dmg`) |
| `kur.sh`, `kaldir.sh` | Kurulum: `~/Applications/Super Arama.app` ve `~/Library/LaunchAgents/me.guer.super-arama.plist` |
| `tamamen-kaldir.sh` | Her yerde arar, her şeyiyle kaldırır (Homebrew, eski sürüm, kopyalar) |
| `test/test.sh` | Deneme betiği |
| `test/ls-deneme.sh` | Uygulamayı LaunchServices'le (Finder/Spotlight gibi) açar |
| `test/isilti-kareleri.sh` | Işıltıdan ekran görüntüleri (CI) |
| `test/cask-deneme.sh` | Homebrew cask'ı uçtan uca: kur, yükselt, kaldır (CI) |
| `test/kaldir-deneme.sh` | `tamamen-kaldir.sh` uçtan uca (CI) |
| `test/cask-yaz.sh` | Denemeler için yerel dmg'li cask |

## Ağ engeli

`kur.sh` uygulamayı bir LaunchAgent ile `sandbox-exec` altında başlatır:
`(deny network* (remote ip))(deny network* (local ip))`. IP üzerinden her bağlantı
işletim sistemince reddedilir; kaynakta da ağ kodu yoktur (`test/test.sh` ikisini
de denetler). Ad çözümleme sistemin kendi servisinden geçtiği için engellenmez,
ama bağlantı kurulamaz.

Web önekleri ve `yt` adresi kendisi oluşturur ve macOS'a "bunu aç" der; ağa
tarayıcı ya da FreeTube çıkar. Açılan uygulamalar engeli devralmaz, çünkü onları
macOS'un başlatıcısı (LaunchServices) başlatır.

Uygulama başka yoldan açılırsa (Finder, Spotlight, macOS'un "Çık ve Yeniden Aç"ı)
engelsiz çalışmaz: `SUPER_ARAMA_AJAN` ortam değişkeni yoksa çalışan kopyaya
ayarları göstermesini söyler ya da başlatıcıyı uyandırır, sonra kapanır.

## Neden böyle (denenip vazgeçilenler)

- **Sağ ⌘ neden F18'e çevriliyor:** Bir değiştirici tuşa tek başına basılıp
  bırakıldığını anlamak için tüm tuşları dinlemek, bunun için de Giriş İzleme
  (Input Monitoring) izni gerekir. Bu izin istenmedi. Onun yerine sağ ⌘,
  `hidutil`'in kullandığı sistem işleviyle klavyede olmayan F18'e çevrilir
  (`Eslem.swift`) ve kutu F18 kısayoluyla açılır; izin gerekmez. Eşleme oturum
  boyunca geçerlidir, uygulama her açılışta yeniden kurar; var olan başka
  eşlemelere dokunmaz.
- **Tarayıcıda gizli pencere neden yok:** macOS, sandbox altındaki bir programın
  başlattığı uygulamaya komut satırı seçeneği geçirmez (`--incognito`,
  `--private-window` ve adres silinir; LaunchServices). Engelsiz bir yardımcıyı
  launchd ile başlatmak da olmaz: sandbox altından `launchctl bootstrap`
  reddedilir. LibreWolf ayrıca kapalıyken başlatma seçeneklerini yok sayar.
  Çözüm: tarayıcının kendisi her zaman gizli kipte (LibreWolf: Settings → Privacy
  & Security → History → Always use private browsing mode); Super Arama adresi
  düz açar.
- **`cg` (ChatGPT) neden yok:** ChatGPT'nin Cloudflare doğrulaması LibreWolf'un
  parmak izi korumasında ve gizli kipte geçmiyor.
- **FreeTube adresi:** Mac'te FreeTube yalnızca `freetube://` adreslerini kabul
  eder; YouTube adresi bunun içine konur (`freetube://https://www.youtube.com/results?…`).
- **Safari:** `/Applications/Safari.app` gizli işaretli bir bağlantıdır;
  `FileManager.enumerator(.skipsHiddenFiles)` onu atlar, bu yüzden klasörler
  `contentsOfDirectory` ile okunur.
- **Dosya araması:** `NSMetadataQuery` tek koşullu bir `NSCompoundPredicate`
  verilince çöker; tek kelimede koşulun kendisi verilir. Yazma durunca aramak için
  `Timer` bu panelde çalışmadı, `DispatchWorkItem` kullanılır.
- **Uygulama adları:** Paket `CFBundleLocalizations` (en, tr) bildirir; yoksa
  `FileManager.displayName` sistemden bağımsız olarak paketin geliştirme dilini kullanır.
- **Derleme:** Komut Satırı Araçları'ndaki en yeni SDK derleyiciden yeni
  olabilir; `derle.sh` çalışan macOS sürümünün SDK'sını seçer.
- **Köşeler:** Bulanık zemin esnetilebilir yuvarlak bir maskeyle kesilir;
  macOS pencere gölgesini de bu maskeye göre çizer.

## Ölçümler (MacBook, Apple Silicon, macOS 26.7)

Boşta işlemci yükü yoktur: zamanlayıcı ya da sürekli çalışan bir şey yok (5 sn
boşta 0 ms işlemci). Bellek 45–100 MB (simgeler önbellekte tutulur).

## Bilinen

- `f` araması Spotlight dizinine dayanır; Spotlight dizinlemesi kapatılırsa çalışmaz.
- Sağ ⌘ eşlemesi yalnızca dahili klavyede denendi.
