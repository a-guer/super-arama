## Super Arama 2.0.1

- Uygulamanın artık kendi simgesi var: halkası kutunun ışıltısındaki renklerle dönen bir büyüteç.
  macOS 26 ve sonrasında katmanlı cam simge olarak görünür (açık, koyu ve renklendirilmiş görünümlere uyar);
  Finder, Spotlight, Launchpad ve Keceli Mağaza'da genel simge yerine bu çıkar.

## Super Arama 2.0.0

- macOS 27 Golden Gate: Xcode 27 / macOS 27 SDK ile derlendi; evrensel ikili (Apple çipi + Intel), en düşük macOS 26.
- Golden Gate'te ayarlar açılırken çıkan "You can't use this version of the application…" hatası için: Xcode 27
  derleyicisi hedef belirtilmezse ikiliyi kendi SDK sürümüne (ör. 27.2) işaretliyordu; SDK işletim sisteminden
  yeniyse Finder/Spotlight uygulamayı açmıyordu. Derleme artık hedefi açıkça macOS 26.0'a sabitler.
- Kutu açılınca kenarı Google'ın dört rengiyle ışıldar: renkler kenarda döner, yumuşak bir hale dışarı taşar.
  Ayarlardan kapatılabilir; Hareketi Azalt açıksa dönmez.
- Homebrew cask ile kurulum (Keceli Mağaza): kurduktan sonra bir kez açınca sormadan kurulur; güncellenince yeni sürüm kendiliğinden açılır.
