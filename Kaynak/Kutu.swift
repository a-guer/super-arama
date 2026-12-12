// Ekranın ortasında açılan arama kutusu. Yazılan uygulama olarak aranır;
// "§" tüm uygulamaları ada göre listeler (ardından yazılan adda süzer);
// "f info.text" yalnızca dosya arar, yazma durunca (300 ms); "yt zsuat" Enter'da
// FreeTube'u o YouTube aramasıyla açar; "sg", "sd", "ss", "sb" Enter'da
// varsayılan tarayıcıda Google, DuckDuckGo, Startpage ya da Brave Search'te arar (gizli pencere için tarayıcı her zaman gizli kipte ayarlanır;
// macOS, ağ engeli altındaki bir programın tarayıcıya seçenek geçirmesine izin vermez). Adres burada oluşturulur ve macOS'a verilir; ağa tarayıcı ya
// da FreeTube çıkar, bu uygulama çıkmaz. Oklar ve Tab seçer,
// PageUp/PageDown uzun listede atlar, Enter ya da tıklama açar; ⌘Enter uygulamayı
// ya da dosyayı Finder'da gösterir. Escape, kısayola yeniden basmak ya da dışarı
// tıklamak kapatır.
//
// Pencere etkinleştirmeyen bir paneldir (Spotlight gibi): açılınca öndeki
// uygulama önde kalır, kapanınca klavye ona döner. Tam ekran uygulamaların ve
// tüm masaüstlerinin üstünde açılır.

import AppKit

private let enCokUygulama = 6
private let enCokDosya = 8
private let dosyaGecikmesi = 0.3 // sn; ara harflerin sorguları atlanır, yazma durunca aranır
private let simgeBoyu: CGFloat = 32
private let sayfaSatiri = 8
private let kutuGenisligi: CGFloat = 600
private let ekranPayi: CGFloat = 24
private let ustOrani: CGFloat = 0.2 // kutunun üst kenarı, ekran yüksekliğinin bu oranında
private let listeEnCok: CGFloat = 440
private let webAramalari: [String: (yazi: String, adres: String)] = [
    "sg": ("Google'da ara", "https://www.google.com/search?q="),
    "sd": ("DuckDuckGo'da ara", "https://duckduckgo.com/?q="),
    "ss": ("Startpage'de ara", "https://www.startpage.com/do/search?q="),
    "sb": ("Brave Search'te ara", "https://search.brave.com/search?q="),
]
private let ic: CGFloat = 10
private let kose: CGFloat = 20
// Pencere kutudan her yanda bu kadar büyüktür; ışıltının halesi ve gölge bu saydam
// boşluğa taşar.
let pay: CGFloat = 44

private enum Satir {
    case baslik(String)
    case durum(String)
    case sonuc(Sonuc)
}

final class KutuPaneli: NSPanel {
    override var canBecomeKey: Bool { true }
}

// Pencerenin içeriği: ortada kutu, çevresinde saydam pay. Paya tıklamak kutunun
// dışına tıklamaktır.
final class KutuKabi: NSView {
    var disariTiklandi: () -> Void = {}
    var kutu: NSRect { bounds.insetBy(dx: pay, dy: pay) }

    override func layout() {
        super.layout()
        for case let uyan as KutuyaUyar in subviews {
            uyan.yerlestir(kutu: kutu, yaricap: kose)
        }
    }

    override func mouseDown(with olay: NSEvent) {
        if kutu.contains(convert(olay.locationInWindow, from: nil)) {
            super.mouseDown(with: olay)
        } else {
            disariTiklandi()
        }
    }
}

final class Kutu: NSObject, NSWindowDelegate, NSTextFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    private let panel: KutuPaneli
    private let kap = KutuKabi()
    private let isilti = Isilti()
    private let giris = NSTextField()
    private let tablo = SecimTablosu()
    private let kaydirma = NSScrollView()
    private var listeYuksekligi: NSLayoutConstraint!

    private let dizin: UygulamaDizini
    private let dosyalar = DosyaArama()
    private var dosyaIsi: DispatchWorkItem?
    private var satirlar: [Satir] = []
    private var simgeler: [String: NSImage] = [:]

    var acik: Bool { panel.isVisible }
    // Deneme kipi (--resim): kutu ekranda görünmez ve klavyeyi almaz, böylece
    // denemeler kullanıcıyı rahatsız etmez, kullanıcının tuşları da denemeye karışmaz.
    var gorunmez = false

    init(dizin: UygulamaDizini) {
        self.dizin = dizin
        panel = KutuPaneli(contentRect: NSRect(x: 0, y: 0, width: kutuGenisligi + 2 * pay, height: 60 + 2 * pay),
                           styleMask: [.borderless, .nonactivatingPanel],
                           backing: .buffered, defer: false)
        super.init()

        // En üst seviyelerden biri: öteki uygulamaların "hep üstte", modal ve uyarı
        // pencereleri (ör. LuLu'nun bağlantı uyarısı) kutuyu örtmesin.
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false // gölgeyi KutuGolgesi çizer
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self

        // Bulanık zemin yuvarlak bir maskeyle kesilir, köşelerde dikdörtgen zemin kalmaz.
        let zemin = NSVisualEffectView()
        zemin.material = .popover
        zemin.blendingMode = .behindWindow
        zemin.state = .active
        zemin.maskImage = Self.koseMaskesi(kose)
        panel.contentView = kap
        kap.disariTiklandi = { [weak self] in self?.kapat() }

        // Alttan üste: hale, gölge, kutu, ışıltının keskin çizgisi.
        let golge = KutuGolgesi()
        for katman in [isilti.hale, golge, zemin, isilti.cizgi] as [NSView] {
            katman.frame = kap.bounds
            katman.autoresizingMask = [.width, .height]
            kap.addSubview(katman)
        }
        zemin.autoresizingMask = []
        zemin.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            zemin.leadingAnchor.constraint(equalTo: kap.leadingAnchor, constant: pay),
            zemin.trailingAnchor.constraint(equalTo: kap.trailingAnchor, constant: -pay),
            zemin.topAnchor.constraint(equalTo: kap.topAnchor, constant: pay),
            zemin.bottomAnchor.constraint(equalTo: kap.bottomAnchor, constant: -pay),
        ])
        let icerik = zemin

        let buyutec = NSImageView(image: NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)!)
        buyutec.symbolConfiguration = .init(pointSize: 20, weight: .regular)
        buyutec.contentTintColor = .secondaryLabelColor

        giris.isBordered = false
        giris.drawsBackground = false
        giris.focusRingType = .none
        giris.font = .systemFont(ofSize: 24)
        giris.cell?.isScrollable = true
        giris.cell?.wraps = false
        giris.delegate = self

        let sutun = NSTableColumn()
        sutun.resizingMask = .autoresizingMask
        tablo.addTableColumn(sutun)
        tablo.headerView = nil
        tablo.style = .plain
        tablo.backgroundColor = .clear
        tablo.intercellSpacing = .zero
        tablo.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        tablo.focusRingType = .none
        tablo.refusesFirstResponder = true
        tablo.dataSource = self
        tablo.delegate = self
        tablo.target = self
        tablo.action = #selector(tiklandi)
        tablo.uzerinde = { [weak self] satir in self?.sec(satir, kaydir: false) }

        kaydirma.documentView = tablo
        kaydirma.drawsBackground = false
        kaydirma.hasVerticalScroller = true
        kaydirma.autohidesScrollers = true
        kaydirma.scrollerStyle = .overlay

        for gorunum in [buyutec, giris, kaydirma] as [NSView] {
            gorunum.translatesAutoresizingMaskIntoConstraints = false
            icerik.addSubview(gorunum)
        }
        listeYuksekligi = kaydirma.heightAnchor.constraint(equalToConstant: 0)
        NSLayoutConstraint.activate([
            buyutec.leadingAnchor.constraint(equalTo: icerik.leadingAnchor, constant: 22),
            buyutec.centerYAnchor.constraint(equalTo: giris.centerYAnchor),
            giris.leadingAnchor.constraint(equalTo: buyutec.trailingAnchor, constant: 12),
            giris.trailingAnchor.constraint(equalTo: icerik.trailingAnchor, constant: -20),
            giris.topAnchor.constraint(equalTo: icerik.topAnchor, constant: 16),
            kaydirma.topAnchor.constraint(equalTo: giris.bottomAnchor, constant: 12),
            kaydirma.leadingAnchor.constraint(equalTo: icerik.leadingAnchor, constant: ic),
            kaydirma.trailingAnchor.constraint(equalTo: icerik.trailingAnchor, constant: -ic),
            kaydirma.bottomAnchor.constraint(equalTo: icerik.bottomAnchor, constant: -ic),
            listeYuksekligi,
        ])

        let kenar = Kenar(yaricap: kose)
        kenar.frame = zemin.bounds
        kenar.autoresizingMask = [.width, .height]
        zemin.addSubview(kenar)

        dizin.yenile()

        // ⌘Enter alan düzenleyicisine komut olarak gelmez; tuş burada yakalanır.
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] olay in
            guard let self, panel.isKeyWindow, olay.keyCode == 36 || olay.keyCode == 76,
                  olay.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command else { return olay }
            finderdaGoster(satir: tablo.selectedRow)
            return nil
        }
    }

    func degistir() {
        acik ? kapat() : ac()
    }

    func ac() {
        guard !acik else { return }
        dizin.yenile { [weak self] in self?.metinDegisti() } // yeni kurulan uygulamalar için
        goster([], baslik: nil)
        konumla()
        if gorunmez {
            panel.alphaValue = 0
            panel.ignoresMouseEvents = true
            panel.orderFrontRegardless()
        } else {
            // Uygulama etkin değil; makeKeyAndOrderFront kutuyu öndeki uygulamanın
            // pencerelerinin arkasında bırakabiliyor. Önce her durumda öne alınır.
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            panel.makeKey()
            panel.makeFirstResponder(giris)
            NSAnimationContext.runAnimationGroup { baglam in
                baglam.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.12
                baglam.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
            }
        }
        kap.layoutSubtreeIfNeeded()
        isilti.baslat(karanlik: kap.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua)
    }

    func yaz(_ metin: String) {
        giris.stringValue = metin
        giris.currentEditor()?.moveToEndOfDocument(nil)
        metinDegisti()
    }

    // Deneme için: kutunun içeriğini PNG olarak yazar, çerçevesini ve satırlarını basar.
    func resim(_ yol: String) {
        guard let gorunum = panel.contentView,
              let bitmap = gorunum.bitmapImageRepForCachingDisplay(in: gorunum.bounds) else { return }
        gorunum.cacheDisplay(in: gorunum.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: yol))
        print("cerceve \(panel.frame) ekran \(panel.screen?.frame ?? .zero) anahtar \(panel.isKeyWindow) secili \(tablo.selectedRow)")
        print("isilti \(isilti.durum.rawValue) pay \(Int((panel.frame.width - kap.kutu.width) / 2)) kutu \(Int(kap.kutu.width))x\(Int(kap.kutu.height))")
        for satir in satirlar {
            switch satir {
            case let .baslik(m): print("baslik \(m)")
            case let .durum(m): print("durum \(m)")
            case let .sonuc(s):
                var ek = s.aciklama ?? ""
                if case let .adres(url, ileAc) = s.tur { ek = "\(url.absoluteString) -> \(ileAc?.lastPathComponent ?? "tarayıcı")" }
                print("sonuc \(s.ad)\t\(ek)")
            }
        }
    }

    func kapat() {
        guard acik else { return }
        dosyaIsi?.cancel()
        dosyalar.iptal()
        giris.stringValue = ""
        isilti.durdur()
        panel.orderOut(nil)
    }

    // Kutu imlecin bulunduğu ekranda, ortada ve üstten ekranın beşte biri aşağıda;
    // pencere kutudan her yanda `pay` kadar büyük.
    private func konumla() {
        let fare = NSEvent.mouseLocation
        let ekran = NSScreen.screens.first { NSMouseInRect(fare, $0.frame, false) } ?? NSScreen.main!
        let alan = ekran.frame
        let genislik = min(kutuGenisligi, alan.width - 2 * ekranPayi)
        let yukseklik = panel.frame.height - 2 * pay
        let ust = alan.maxY - alan.height * ustOrani
        let kutu = NSRect(x: alan.midX - genislik / 2, y: ust - yukseklik, width: genislik, height: yukseklik)
        panel.setFrame(kutu.insetBy(dx: -pay, dy: -pay), display: false)
    }

    // Kutu yalnızca aşağı doğru büyür; üst kenarı yerinde kalır.
    private func boyutla() {
        let liste = satirlar.isEmpty ? 0 : min(tablo.satirlarinYuksekligi(), listeEnCok)
        listeYuksekligi.constant = liste
        let ust = panel.frame.maxY
        let kutuYuksekligi = 16 + giris.intrinsicContentSize.height + 12 + liste + (satirlar.isEmpty ? 4 : ic)
        let yukseklik = kutuYuksekligi + 2 * pay
        panel.setFrame(NSRect(x: panel.frame.minX, y: ust - yukseklik, width: panel.frame.width, height: yukseklik),
                       display: true)
    }

    // Esnetilebilir yuvarlak köşe: köşeler sabit kalır, yalnızca kenarlar uzar.
    private static func koseMaskesi(_ r: CGFloat) -> NSImage {
        let boy = 2 * r + 1
        let resim = NSImage(size: NSSize(width: boy, height: boy), flipped: false) { alan in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: alan, xRadius: r, yRadius: r).fill()
            return true
        }
        resim.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r)
        resim.resizingMode = .stretch
        return resim
    }

    func windowDidResignKey(_ notification: Notification) {
        kapat() // dışarı tıklandı ya da başka bir pencere öne geldi
    }

    // MARK: Arama

    func controlTextDidChange(_ obj: Notification) {
        metinDegisti()
    }

    private func metinDegisti() {
        guard acik else { return }
        dosyaIsi?.cancel()
        dosyalar.iptal()

        let metin = giris.stringValue
        if metin.hasPrefix("§") {
            let liste = dizin.hepsi(suzgec: String(metin.dropFirst()))
            goster(liste, baslik: nil, durum: liste.isEmpty ? "Bulunamadı" : nil)
            return
        }

        // Önek: ilk kelime, ardından en az bir boşluk.
        if let bosluk = metin.firstIndex(where: \.isWhitespace) {
            let onek = String(metin[..<bosluk])
            let kalan = String(metin[bosluk...]).trimmingCharacters(in: .whitespaces)
            if onek == "f" {
                dosyaAra(kelimeler(kalan))
                return
            }
            if onek == "yt" {
                youtubeAra(kalan)
                return
            }
            if let web = webAramalari[onek] {
                let tarayici = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://")!)
                eylemGoster("\(web.yazi): \(kalan)", adres: web.adres + kodla(kalan), ileAc: nil,
                            simge: tarayici?.path, bos: kalan.isEmpty)
                return
            }
        }

        let terimler = kelimeler(metin)
        let liste = terimler.isEmpty ? [] : dizin.ara(terimler, enCok: enCokUygulama)
        goster(liste, baslik: "Uygulamalar", durum: !terimler.isEmpty && liste.isEmpty ? "Bulunamadı" : nil)
    }

    // FreeTube YouTube arama adresini kendi arama sayfasında açar. Mac'te yalnızca
    // kendi freetube:// adreslerini kabul eder; YouTube adresi bunun içine konur.
    private func youtubeAra(_ sorgu: String) {
        guard let freetube = dizin.uygulamalar.first(where: { $0.adlar.contains("freetube") }) else {
            goster([], baslik: nil, durum: "FreeTube kurulu değil")
            return
        }
        eylemGoster("FreeTube'da ara: \(sorgu)",
                    adres: "freetube://https://www.youtube.com/results?search_query=" + kodla(sorgu),
                    ileAc: URL(fileURLWithPath: freetube.yol), simge: freetube.yol, bos: sorgu.isEmpty)
    }

    // Enter'da tek bir işi yapan satır, ör. "Google'da ara: zsuat".
    private func eylemGoster(_ yazi: String, adres: String, ileAc: URL?, simge: String?, bos: Bool) {
        guard !bos, let url = URL(string: adres) else {
            goster([], baslik: nil)
            return
        }
        goster([Sonuc(ad: yazi, aciklama: nil, yol: simge ?? "", tur: .adres(url, ileAc: ileAc))], baslik: nil)
    }

    private func kodla(_ metin: String) -> String {
        var izinli = CharacterSet.urlQueryAllowed
        izinli.remove(charactersIn: "&+=?#/")
        return metin.addingPercentEncoding(withAllowedCharacters: izinli) ?? ""
    }

    private func kelimeler(_ metin: String) -> [String] {
        metin.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    private func dosyaAra(_ terimler: [String]) {
        guard !terimler.isEmpty else {
            goster([], baslik: "Dosyalar")
            return
        }
        goster([], baslik: "Dosyalar", durum: "Aranıyor…")
        let is_ = DispatchWorkItem { [weak self] in
            self?.dosyalar.ara(terimler, enCok: enCokDosya) { liste in
                self?.goster(liste, baslik: "Dosyalar", durum: liste.isEmpty ? "Dosya bulunamadı" : nil)
            }
        }
        dosyaIsi = is_
        DispatchQueue.main.asyncAfter(deadline: .now() + dosyaGecikmesi, execute: is_)
    }

    private func goster(_ sonuclar: [Sonuc], baslik: String?, durum: String? = nil) {
        satirlar = []
        if let baslik, !sonuclar.isEmpty { satirlar.append(.baslik(baslik)) }
        satirlar += sonuclar.map(Satir.sonuc)
        if let durum { satirlar.append(.durum(durum)) }
        tablo.reloadData()
        boyutla()
        tablo.scrollRowToVisible(0)
        sec(ilkSonuc() ?? -1, kaydir: false)
    }

    // MARK: Seçim ve açma

    private func sonucMu(_ satir: Int) -> Bool {
        guard satirlar.indices.contains(satir), case .sonuc = satirlar[satir] else { return false }
        return true
    }

    private func ilkSonuc() -> Int? { satirlar.indices.first(where: sonucMu) }

    private func sec(_ satir: Int, kaydir: Bool = true) {
        guard sonucMu(satir) else {
            if satir < 0 { tablo.deselectAll(nil) }
            return
        }
        tablo.selectRowIndexes([satir], byExtendingSelection: false)
        if kaydir { tablo.scrollRowToVisible(satir) }
    }

    // Sonuç satırları arasında adım adım; uçlardan öbür uca döner.
    private func ilerle(_ adim: Int, dondur: Bool) {
        let sonuclar = satirlar.indices.filter(sonucMu)
        guard !sonuclar.isEmpty else { return }
        let simdiki = sonuclar.firstIndex(of: tablo.selectedRow) ?? 0
        var yeni = simdiki + adim
        if dondur {
            yeni = ((yeni % sonuclar.count) + sonuclar.count) % sonuclar.count
        } else {
            yeni = min(max(yeni, 0), sonuclar.count - 1)
        }
        sec(sonuclar[yeni])
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy komut: Selector) -> Bool {
        switch komut {
        case #selector(NSResponder.cancelOperation(_:)): kapat()
        case #selector(NSResponder.moveDown(_:)), #selector(NSResponder.insertTab(_:)): ilerle(1, dondur: true)
        case #selector(NSResponder.moveUp(_:)), #selector(NSResponder.insertBacktab(_:)): ilerle(-1, dondur: true)
        case #selector(NSResponder.scrollPageDown(_:)), #selector(NSResponder.pageDown(_:)): ilerle(sayfaSatiri, dondur: false)
        case #selector(NSResponder.scrollPageUp(_:)), #selector(NSResponder.pageUp(_:)): ilerle(-sayfaSatiri, dondur: false)
        case #selector(NSResponder.insertNewline(_:)): ac(satir: tablo.selectedRow)
        default: return false
        }
        return true
    }

    // Uygulama ya da dosya ise Finder'da seçili gösterir; ötekilerde Enter gibi davranır.
    private func finderdaGoster(satir: Int) {
        guard satirlar.indices.contains(satir), case let .sonuc(sonuc) = satirlar[satir] else { return }
        switch sonuc.tur {
        case .uygulama, .dosya:
            kapat()
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: sonuc.yol)])
        default:
            ac(satir: satir)
        }
    }

    @objc private func tiklandi() {
        ac(satir: tablo.clickedRow)
    }

    private func ac(satir: Int) {
        guard satirlar.indices.contains(satir), case let .sonuc(sonuc) = satirlar[satir] else { return }
        kapat()
        let ayar = NSWorkspace.OpenConfiguration()
        switch sonuc.tur {
        case .uygulama:
            dizin.kullanildi(sonuc.yol)
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: sonuc.yol), configuration: ayar)
        case .dosya:
            NSWorkspace.shared.open(URL(fileURLWithPath: sonuc.yol))
        case let .adres(url, ileAc?):
            NSWorkspace.shared.open([url], withApplicationAt: ileAc, configuration: ayar)
        case let .adres(url, nil):
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Tablo

    func numberOfRows(in tableView: NSTableView) -> Int { satirlar.count }

    func tableView(_ tableView: NSTableView, heightOfRow satir: Int) -> CGFloat {
        switch satirlar[satir] {
        case .baslik: 26
        case .durum: 32
        case .sonuc: simgeBoyu + 12
        }
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow satir: Int) -> Bool { sonucMu(satir) }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? { YuvarlakSatir() }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row satir: Int) -> NSView? {
        switch satirlar[satir] {
        case let .baslik(metin):
            return yazi(metin, boyut: 11, kalin: true, renk: .secondaryLabelColor, sol: 10)
        case let .durum(metin):
            return yazi(metin, boyut: 14, kalin: false, renk: .secondaryLabelColor, sol: 10)
        case let .sonuc(sonuc):
            return sonucGorunumu(sonuc)
        }
    }

    private func yazi(_ metin: String, boyut: CGFloat, kalin: Bool, renk: NSColor, sol: CGFloat) -> NSView {
        let kap = NSView()
        let etiket = NSTextField(labelWithString: metin)
        etiket.font = kalin ? .boldSystemFont(ofSize: boyut) : .systemFont(ofSize: boyut)
        etiket.textColor = renk
        etiket.translatesAutoresizingMaskIntoConstraints = false
        kap.addSubview(etiket)
        NSLayoutConstraint.activate([
            etiket.leadingAnchor.constraint(equalTo: kap.leadingAnchor, constant: sol),
            etiket.centerYAnchor.constraint(equalTo: kap.centerYAnchor),
        ])
        return kap
    }

    private func sonucGorunumu(_ sonuc: Sonuc) -> NSView {
        let simge = NSImageView(image: simge(sonuc.yol))
        let ad = NSTextField(labelWithString: sonuc.ad)
        ad.font = .systemFont(ofSize: 15)
        ad.lineBreakMode = .byTruncatingMiddle
        let yazilar = NSStackView(views: [ad])
        yazilar.orientation = .vertical
        yazilar.alignment = .leading
        yazilar.spacing = 1
        if let aciklama = sonuc.aciklama {
            let alt = NSTextField(labelWithString: aciklama)
            alt.font = .systemFont(ofSize: 11)
            alt.textColor = .secondaryLabelColor
            alt.lineBreakMode = .byTruncatingHead
            yazilar.addArrangedSubview(alt)
        }
        let kap = NSView()
        for gorunum in [simge, yazilar] as [NSView] {
            gorunum.translatesAutoresizingMaskIntoConstraints = false
            kap.addSubview(gorunum)
        }
        NSLayoutConstraint.activate([
            simge.leadingAnchor.constraint(equalTo: kap.leadingAnchor, constant: 10),
            simge.centerYAnchor.constraint(equalTo: kap.centerYAnchor),
            simge.widthAnchor.constraint(equalToConstant: simgeBoyu),
            simge.heightAnchor.constraint(equalToConstant: simgeBoyu),
            yazilar.leadingAnchor.constraint(equalTo: simge.trailingAnchor, constant: 12),
            yazilar.trailingAnchor.constraint(lessThanOrEqualTo: kap.trailingAnchor, constant: -10),
            yazilar.centerYAnchor.constraint(equalTo: kap.centerYAnchor),
        ])
        return kap
    }

    private func simge(_ yol: String) -> NSImage {
        if let simge = simgeler[yol] { return simge }
        let simge = NSWorkspace.shared.icon(forFile: yol)
        simgeler[yol] = simge
        return simge
    }
}

// Fare gerçekten hareket edince altındaki satırı seçtirir: liste klavyeyle
// kayarken imlecin altına gelen satır seçimi çekmez.
final class SecimTablosu: NSTableView {
    var uzerinde: (Int) -> Void = { _ in }
    private var izleme: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let izleme { removeTrackingArea(izleme) }
        izleme = NSTrackingArea(rect: bounds, options: [.mouseMoved, .activeAlways, .inVisibleRect], owner: self)
        addTrackingArea(izleme!)
    }

    override func mouseMoved(with event: NSEvent) {
        let satir = row(at: convert(event.locationInWindow, from: nil))
        if satir >= 0, satir != selectedRow { uzerinde(satir) }
    }

    func satirlarinYuksekligi() -> CGFloat {
        numberOfRows == 0 ? 0 : rect(ofRow: numberOfRows - 1).maxY
    }
}

// Kutunun ince kenar çizgisi. Tıklamaları altındakilere bırakır.
final class Kenar: NSView {
    private let yaricap: CGFloat

    init(yaricap: CGFloat) {
        self.yaricap = yaricap
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        let yol = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: yaricap - 0.5, yRadius: yaricap - 0.5)
        yol.lineWidth = 1
        NSColor.labelColor.withAlphaComponent(0.12).setStroke()
        yol.stroke()
    }
}

final class YuvarlakSatir: NSTableRowView {
    override func drawSelection(in dirtyRect: NSRect) {
        NSColor.labelColor.withAlphaComponent(0.12).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10).fill()
    }
}
