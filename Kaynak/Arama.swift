// Uygulama ve dosya araması. Uygulamalar bilinen klasörlerdeki .app paketlerinden
// okunur; dosyaları Spotlight dizini (NSMetadataQuery) bulur. İkisi de yereldir,
// hiçbir yere bağlanılmaz.

import AppKit

struct Sonuc {
    enum Tur {
        case uygulama
        case dosya
        case adres(URL, ileAc: URL?) // ileAc boşsa varsayılan tarayıcıda
    }

    let ad: String
    let aciklama: String?
    let yol: String // simgesi gösterilen dosya
    let tur: Tur
}

// Karşılaştırma için: küçük harf, Türkçe harfler ve aksanlar sade ("Sistem Ayarları" -> "sistem ayarlari").
func sadele(_ metin: String) -> String {
    metin.lowercased(with: Locale(identifier: "tr"))
        .folding(options: [.diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "tr"))
        .replacingOccurrences(of: "ı", with: "i")
}

struct Uygulama {
    let ad: String          // Finder'da görünen, dile göre çevrilmiş ad
    let adlar: [String]     // aranan adlar, sadeleştirilmiş (çevrilmiş ve İngilizce)
    let yol: String
}

final class UygulamaDizini {
    private static let klasorler = [
        "/Applications", "/Applications/Utilities",
        "/System/Applications", "/System/Applications/Utilities",
        NSHomeDirectory() + "/Applications",
    ]
    private static let ekler = ["/System/Library/CoreServices/Finder.app"]

    private(set) var uygulamalar: [Uygulama] = []
    private let kuyruk = DispatchQueue(label: "uygulama-dizini")
    private let kullanim = UserDefaults.standard

    // Klasörleri arka planda yeniden okur; bitince ana iş parçacığında haber verir.
    func yenile(bitince: @escaping () -> Void = {}) {
        kuyruk.async {
            let yeni = Self.oku()
            DispatchQueue.main.async {
                self.uygulamalar = yeni
                bitince()
            }
        }
    }

    private static func oku() -> [Uygulama] {
        let fm = FileManager.default
        var yollar: [String] = []
        // .app paketlerinin içine inilmez; "Xcode/…" gibi alt klasörlere bir kat inilir.
        // Gizli işareti olanlar da okunur: /Applications/Safari.app gizli bir bağlantıdır.
        func gez(_ klasor: String, derinlik: Int) {
            for ad in (try? fm.contentsOfDirectory(atPath: klasor)) ?? [] where !ad.hasPrefix(".") {
                let yol = klasor + "/" + ad
                if ad.hasSuffix(".app") {
                    yollar.append(yol)
                } else if derinlik > 0, !klasorler.contains(yol) {
                    var klasorMu: ObjCBool = false
                    if fm.fileExists(atPath: yol, isDirectory: &klasorMu), klasorMu.boolValue {
                        gez(yol, derinlik: derinlik - 1)
                    }
                }
            }
        }
        for klasor in klasorler { gez(klasor, derinlik: 1) }
        yollar += ekler.filter { fm.fileExists(atPath: $0) }

        var gorulen = Set<String>()
        return yollar.compactMap { yol in
            let gercek = URL(fileURLWithPath: yol).resolvingSymlinksInPath().path
            guard gorulen.insert(gercek).inserted else { return nil }
            let ad = (fm.displayName(atPath: yol) as NSString).deletingPathExtension
            var adlar = [ad, (yol as NSString).lastPathComponent.replacingOccurrences(of: ".app", with: "")]
            if let bilgi = Bundle(path: yol)?.infoDictionary {
                adlar += [bilgi["CFBundleDisplayName"], bilgi["CFBundleName"]].compactMap { $0 as? String }
            }
            return Uygulama(ad: ad, adlar: Array(Set(adlar.map(sadele))), yol: yol)
        }
    }

    // Ayarlarda kapatılan uygulamalar; aramada ve § listesinde çıkmaz.
    var gizli: Set<String> {
        Set(kullanim.stringArray(forKey: "gizliUygulamalar") ?? [])
    }

    func gizle(_ yol: String, _ gizlensin: Bool) {
        var liste = gizli
        if gizlensin { liste.insert(yol) } else { liste.remove(yol) }
        kullanim.set(liste.sorted(), forKey: "gizliUygulamalar")
    }

    func kullanildi(_ yol: String) {
        var sayilar = kullanim.dictionary(forKey: "kullanim") as? [String: Int] ?? [:]
        sayilar[yol, default: 0] += 1
        kullanim.set(sayilar, forKey: "kullanim")
    }

    // GNOME'daki gibi sıralama: önce eşleşme türü (adın başı, bir kelimenin başı,
    // adın içi), sonra kullanım sıklığı. Her kelime eşleşmeli.
    func ara(_ kelimeler: [String], enCok: Int) -> [Sonuc] {
        let kelimeler = kelimeler.map(sadele)
        let sayilar = kullanim.dictionary(forKey: "kullanim") as? [String: Int] ?? [:]
        let gizli = gizli
        var bulunan: [(derece: Int, sayi: Int, uygulama: Uygulama)] = []
        for uygulama in uygulamalar where !gizli.contains(uygulama.yol) {
            var enKotu = 0
            for kelime in kelimeler {
                guard let derece = uygulama.adlar.compactMap({ Self.derece(kelime, $0) }).min() else {
                    enKotu = -1
                    break
                }
                enKotu = max(enKotu, derece)
            }
            if enKotu >= 0 {
                bulunan.append((enKotu, sayilar[uygulama.yol] ?? 0, uygulama))
            }
        }
        bulunan.sort {
            if $0.derece != $1.derece { return $0.derece < $1.derece }
            if $0.sayi != $1.sayi { return $0.sayi > $1.sayi }
            return $0.uygulama.ad.localizedStandardCompare($1.uygulama.ad) == .orderedAscending
        }
        return bulunan.prefix(enCok).map { Self.sonuc($0.uygulama) }
    }

    private static func derece(_ kelime: String, _ ad: String) -> Int? {
        if ad.hasPrefix(kelime) { return 0 }
        guard let aralik = ad.range(of: kelime) else { return nil }
        let once = ad[ad.index(before: aralik.lowerBound)]
        return once.isLetter || once.isNumber ? 2 : 1
    }

    // "§" listesi: tüm uygulamalar ada göre, ardından yazılan adda süzülür.
    func hepsi(suzgec: String) -> [Sonuc] {
        let suzgec = sadele(suzgec.trimmingCharacters(in: .whitespaces))
        let gizli = gizli
        return uygulamalar
            .filter { !gizli.contains($0.yol) && (suzgec.isEmpty || sadele($0.ad).contains(suzgec)) }
            .sorted { $0.ad.localizedStandardCompare($1.ad) == .orderedAscending }
            .map(Self.sonuc)
    }

    private static func sonuc(_ u: Uygulama) -> Sonuc {
        Sonuc(ad: u.ad, aciklama: nil, yol: u.yol, tur: .uygulama)
    }
}

// Ev klasöründe adında tüm kelimeler geçen dosyalar, son değişene göre.
final class DosyaArama {
    private var sorgu: NSMetadataQuery?
    private var gozlemci: NSObjectProtocol?

    func ara(_ kelimeler: [String], enCok: Int, bitince: @escaping ([Sonuc]) -> Void) {
        iptal()
        let sorgu = NSMetadataQuery()
        let kosullar = kelimeler.map {
            NSPredicate(format: "%K LIKE[cd] %@", NSMetadataItemFSNameKey, "*\($0)*")
        }
        // NSMetadataQuery tek koşullu bir "ve" kabul etmez.
        sorgu.predicate = kosullar.count == 1 ? kosullar[0] : NSCompoundPredicate(andPredicateWithSubpredicates: kosullar)
        sorgu.searchScopes = [NSMetadataQueryUserHomeScope]
        sorgu.sortDescriptors = [NSSortDescriptor(key: NSMetadataItemFSContentChangeDateKey, ascending: false)]
        gozlemci = NotificationCenter.default.addObserver(
            forName: .NSMetadataQueryDidFinishGathering, object: sorgu, queue: .main
        ) { [weak self] _ in
            sorgu.disableUpdates()
            let ev = NSHomeDirectory()
            var sonuclar: [Sonuc] = []
            for i in 0..<sorgu.resultCount where sonuclar.count < enCok {
                guard let oge = sorgu.result(at: i) as? NSMetadataItem,
                      let yol = oge.value(forAttribute: NSMetadataItemPathKey) as? String,
                      !Self.gizli(yol, ev: ev) else { continue }
                var klasor = (yol as NSString).deletingLastPathComponent
                if klasor.hasPrefix(ev) { klasor = "~" + klasor.dropFirst(ev.count) }
                sonuclar.append(Sonuc(ad: (yol as NSString).lastPathComponent, aciklama: klasor,
                                      yol: yol, tur: .dosya))
            }
            self?.iptal()
            bitince(sonuclar)
        }
        self.sorgu = sorgu
        sorgu.start()
    }

    // ~/Library ve gizli klasörlerdeki dosyalar gösterilmez (uygulamaların iç dosyaları).
    private static func gizli(_ yol: String, ev: String) -> Bool {
        yol.hasPrefix(ev + "/Library/") || yol.dropFirst(ev.count).contains("/.")
    }

    func iptal() {
        sorgu?.stop()
        sorgu = nil
        if let gozlemci { NotificationCenter.default.removeObserver(gozlemci) }
        gozlemci = nil
    }
}
