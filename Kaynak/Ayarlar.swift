// Ayarlar penceresi: üstte kutunun ışıltısı (Isilti.swift) için bir anahtar; altında
// yüklü her uygulamanın yanında bir anahtar. Kapatılan uygulamalar aramada ve
// § listesinde çıkmaz. Pencere, Super Arama Finder'dan,
// Launchpad'den ya da Spotlight'tan açılınca gelir (main.swift); arama kutusundan
// girilmez.

import AppKit

final class Ayarlar: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate {
    private let dizin: UygulamaDizini
    private var pencere: NSWindow?
    private let tablo = NSTableView()
    private let suzgec = NSSearchField()
    private var liste: [Uygulama] = []
    private var simgeler: [String: NSImage] = [:]

    init(dizin: UygulamaDizini) {
        self.dizin = dizin
    }

    func goster() {
        if pencere == nil { kur() }
        dizin.yenile { [weak self] in self?.listele() }
        listele()
        pencere?.center()
        pencere?.makeKeyAndOrderFront(nil)
        pencere?.makeFirstResponder(suzgec)
        NSApp.activate()
    }

    private func kur() {
        let pencere = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 580),
                               styleMask: [.titled, .closable, .resizable, .miniaturizable],
                               backing: .buffered, defer: false)
        pencere.title = "Super Arama Ayarları"
        pencere.isReleasedWhenClosed = false
        pencere.minSize = NSSize(width: 360, height: 300)
        pencere.collectionBehavior = [.moveToActiveSpace]

        let isiltiYazisi = NSTextField(labelWithString: "Kutu açılınca kenarı renkli ışıldasın")
        isiltiYazisi.lineBreakMode = .byTruncatingTail
        let isiltiAnahtari = NSSwitch()
        isiltiAnahtari.state = Isilti.acik ? .on : .off
        isiltiAnahtari.target = self
        isiltiAnahtari.action = #selector(isiltiDegisti(_:))
        isiltiAnahtari.setAccessibilityLabel(isiltiYazisi.stringValue)
        // Yazı boşluğu doldurur, anahtar sağa yaslanır.
        isiltiYazisi.setContentHuggingPriority(.defaultLow, for: .horizontal)
        isiltiYazisi.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let isiltiSatiri = NSStackView(views: [isiltiYazisi, isiltiAnahtari])
        isiltiSatiri.orientation = .horizontal
        isiltiSatiri.spacing = 10

        let ayrac = NSBox()
        ayrac.boxType = .separator

        let aciklama = NSTextField(wrappingLabelWithString:
            "Kapattığınız uygulamalar aramada ve § listesinde çıkmaz.")
        aciklama.textColor = .secondaryLabelColor

        suzgec.placeholderString = "Uygulama süz"
        suzgec.delegate = self

        let sutun = NSTableColumn()
        sutun.resizingMask = .autoresizingMask
        tablo.addTableColumn(sutun)
        tablo.headerView = nil
        tablo.style = .inset
        tablo.rowHeight = 36
        tablo.selectionHighlightStyle = .none
        tablo.dataSource = self
        tablo.delegate = self

        let kaydirma = NSScrollView()
        kaydirma.documentView = tablo
        kaydirma.hasVerticalScroller = true
        kaydirma.borderType = .noBorder

        let yigin = NSStackView(views: [isiltiSatiri, ayrac, aciklama, suzgec, kaydirma])
        yigin.orientation = .vertical
        yigin.alignment = .leading
        yigin.spacing = 10
        yigin.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        for gorunum in [isiltiSatiri, ayrac, aciklama, suzgec, kaydirma] {
            gorunum.widthAnchor.constraint(equalTo: yigin.widthAnchor, constant: -32).isActive = true
        }
        pencere.contentView = yigin
        self.pencere = pencere
    }

    private func listele() {
        let aranan = sadele(suzgec.stringValue.trimmingCharacters(in: .whitespaces))
        liste = dizin.uygulamalar
            .filter { aranan.isEmpty || $0.adlar.contains { $0.contains(aranan) } }
            .sorted { $0.ad.localizedStandardCompare($1.ad) == .orderedAscending }
        tablo.reloadData()
    }

    func controlTextDidChange(_ obj: Notification) {
        listele()
    }

    func numberOfRows(in tableView: NSTableView) -> Int { liste.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row satir: Int) -> NSView? {
        let uygulama = liste[satir]
        let simge = NSImageView(image: simge(uygulama.yol))
        let ad = NSTextField(labelWithString: uygulama.ad)
        ad.lineBreakMode = .byTruncatingTail
        let anahtar = NSSwitch()
        anahtar.controlSize = .small
        anahtar.state = dizin.gizli.contains(uygulama.yol) ? .off : .on
        anahtar.tag = satir
        anahtar.target = self
        anahtar.action = #selector(degisti(_:))

        let kap = NSView()
        for gorunum in [simge, ad, anahtar] as [NSView] {
            gorunum.translatesAutoresizingMaskIntoConstraints = false
            kap.addSubview(gorunum)
        }
        NSLayoutConstraint.activate([
            simge.leadingAnchor.constraint(equalTo: kap.leadingAnchor, constant: 4),
            simge.centerYAnchor.constraint(equalTo: kap.centerYAnchor),
            simge.widthAnchor.constraint(equalToConstant: 24),
            simge.heightAnchor.constraint(equalToConstant: 24),
            ad.leadingAnchor.constraint(equalTo: simge.trailingAnchor, constant: 10),
            ad.centerYAnchor.constraint(equalTo: kap.centerYAnchor),
            ad.trailingAnchor.constraint(lessThanOrEqualTo: anahtar.leadingAnchor, constant: -10),
            anahtar.trailingAnchor.constraint(equalTo: kap.trailingAnchor, constant: -4),
            anahtar.centerYAnchor.constraint(equalTo: kap.centerYAnchor),
        ])
        return kap
    }

    @objc private func isiltiDegisti(_ anahtar: NSSwitch) {
        UserDefaults.standard.set(anahtar.state == .on, forKey: Isilti.ayarAnahtari)
    }

    @objc private func degisti(_ anahtar: NSSwitch) {
        guard liste.indices.contains(anahtar.tag) else { return }
        dizin.gizle(liste[anahtar.tag].yol, anahtar.state == .off)
    }

    private func simge(_ yol: String) -> NSImage {
        if let simge = simgeler[yol] { return simge }
        let simge = NSWorkspace.shared.icon(forFile: yol)
        simgeler[yol] = simge
        return simge
    }
}
