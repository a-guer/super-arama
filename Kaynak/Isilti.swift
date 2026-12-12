// Arama kutusunun çevresindeki gökkuşağı ışıltısı (Google'ın AI Mode kutusundaki gibi):
// Google'ın dört rengi konik bir geçişte kutunun kenarında döner. İki katmandır:
//   hale  — aynı geçiş, kalın çizgi + Gauss bulanıklığı; kutunun arkasında, dışarı taşar
//   çizgi — 2 pt keskin kenar; kutunun üstünde
// Açılışta hale belirip yayla oturur, renkler ilk 1,2 sn'de bir tam tur hızla döner,
// sonra yavaşlar; hale dinlenme parlaklığına iner ve yavaşça nefes alır. Hareketi
// Azalt açıksa yalnız belirir. Ayarlardan kapatılabilir (`isilti`).
//
// Hepsi Core Animation: kareleri pencere sunucusu çizer, uygulama işlemci harcamaz.
// Kutu kapanınca canlandırmalar kaldırılır.

import AppKit
import CoreImage
import QuartzCore

enum IsiltiDurumu: String {
    case durgun   // kutu kapalı
    case kapali   // ayarlarda kapatıldı
    case donuyor
    case sabit    // Hareketi Azalt açık
}

private let renkler: [CGColor] = [
    0x4285F4, // mavi
    0xEA4335, // kırmızı
    0xFBBC04, // sarı
    0x34A853, // yeşil
    0x4285F4, // başa dönüş: geçiş dikişsiz olsun
].map { onaltilik in
    CGColor(srgbRed: CGFloat((onaltilik >> 16) & 0xFF) / 255,
            green: CGFloat((onaltilik >> 8) & 0xFF) / 255,
            blue: CGFloat(onaltilik & 0xFF) / 255, alpha: 1)
}

private enum Zaman {
    static let belirme: CFTimeInterval = 0.35
    static let hizliTur: CFTimeInterval = 1.2
    static let yavasTur: CFTimeInterval = 7
    static let oturma: CFTimeInterval = 2.0
    static let nefes: CFTimeInterval = 2.6
}

final class Isilti {
    let hale = IsiltiKatmani(tur: .hale)
    let cizgi = IsiltiKatmani(tur: .cizgi)
    private(set) var durum: IsiltiDurumu = .durgun

    static let ayarAnahtari = "isilti"
    static var acik: Bool { UserDefaults.standard.bool(forKey: ayarAnahtari) }

    func baslat(karanlik: Bool) {
        durdur()
        guard Self.acik else {
            hale.isHidden = true
            cizgi.isHidden = true
            durum = .kapali
            return
        }
        hale.isHidden = false
        cizgi.isHidden = false
        let azHareket = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let simdi = CACurrentMediaTime()
        // Açık zeminde parlak renkler daha baskın görünür; hale biraz kısılır.
        hale.baslat(simdi: simdi, azHareket: azHareket, dinlenme: karanlik ? 0.85 : 0.7)
        cizgi.baslat(simdi: simdi, azHareket: azHareket, dinlenme: 0.9)
        durum = azHareket ? .sabit : .donuyor
    }

    func durdur() {
        hale.durdur()
        cizgi.durdur()
        durum = .durgun
    }
}

// Kutu kabı (KutuKabi) kutunun yerini değiştikçe bunu çağırır.
protocol KutuyaUyar: NSView {
    func yerlestir(kutu: NSRect, yaricap: CGFloat)
}

final class IsiltiKatmani: NSView, KutuyaUyar {
    enum Tur { case hale, cizgi }

    private let tur: Tur
    private let kok = CALayer()
    private let kesit = CALayer()         // çizgi şekliyle kesilir; dönmez, açılışta büyür
    private let maske = CAShapeLayer()
    private let renk = CAGradientLayer()  // konik geçiş; döner

    init(tur: Tur) {
        self.tur = tur
        super.init(frame: .zero)
        // Katmanı bu görünüm barındırır (layer-hosting): AppKit içine karışmaz.
        layer = kok
        wantsLayer = true
        layerUsesCoreImageFilters = true

        renk.type = .conic
        renk.colors = renkler
        renk.startPoint = CGPoint(x: 0.5, y: 0.5)
        renk.endPoint = CGPoint(x: 0.5, y: 1)

        maske.fillColor = nil
        maske.strokeColor = CGColor(gray: 0, alpha: 1)
        maske.lineWidth = tur == .hale ? 12 : 2

        kesit.mask = maske
        kesit.addSublayer(renk)
        kok.addSublayer(kesit)
        kok.opacity = 0
        if tur == .hale, let bulanik = CIFilter(name: "CIGaussianBlur", parameters: [kCIInputRadiusKey: 18]) {
            // Bulanıklık kökte: kesilmiş (maskeli) çizginin tamamını yumuşatır.
            kok.filters = [bulanik]
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func yerlestir(kutu: NSRect, yaricap: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        kesit.bounds = kok.bounds
        kesit.position = CGPoint(x: kok.bounds.midX, y: kok.bounds.midY)
        maske.frame = kesit.bounds
        // Çizgi kutunun içine, kenarın tam üstüne oturur; hale kenarın iki yanına taşar.
        let icPay: CGFloat = tur == .cizgi ? maske.lineWidth / 2 : 0
        let sekil = kutu.insetBy(dx: icPay, dy: icPay)
        let r = max(yaricap - icPay, 0)
        maske.path = CGPath(roundedRect: sekil, cornerWidth: r, cornerHeight: r, transform: nil)
        // Döndükçe her köşeyi örtsün diye köşegen boyunda kare, kutunun ortasında.
        let kenar = hypot(kok.bounds.width, kok.bounds.height)
        renk.bounds = CGRect(x: 0, y: 0, width: kenar, height: kenar)
        renk.position = CGPoint(x: kutu.midX, y: kutu.midY)
        CATransaction.commit()
    }

    func baslat(simdi t0: CFTimeInterval, azHareket: Bool, dinlenme: Float) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        kok.opacity = dinlenme
        CATransaction.commit()

        if azHareket {
            let belir = CABasicAnimation(keyPath: "opacity")
            belir.fromValue = 0
            belir.toValue = dinlenme
            belir.duration = 0.3
            belir.timingFunction = CAMediaTimingFunction(name: .easeOut)
            kok.add(belir, forKey: "belir")
            return
        }

        // Renkler saat yönünde: önce bir tam tur hızla, sonra sürekli yavaş. Hızlı turun
        // sonundaki hız yavaş turunkine eşit, böylece geçişte takılma olmaz.
        let hizli = CABasicAnimation(keyPath: "transform.rotation.z")
        hizli.fromValue = 0
        hizli.toValue = -2 * Double.pi
        hizli.beginTime = t0
        hizli.duration = Zaman.hizliTur
        let sonEgim = Float(Zaman.hizliTur / Zaman.yavasTur) // normalleştirilmiş son hız
        hizli.timingFunction = CAMediaTimingFunction(controlPoints: 0.3, 0.75, 0.6, 1 - 0.4 * sonEgim)
        hizli.fillMode = .forwards
        hizli.isRemovedOnCompletion = false
        renk.add(hizli, forKey: "hizliTur")

        let yavas = CABasicAnimation(keyPath: "transform.rotation.z")
        yavas.fromValue = -2 * Double.pi
        yavas.toValue = -4 * Double.pi
        yavas.beginTime = t0 + Zaman.hizliTur
        yavas.duration = Zaman.yavasTur
        yavas.repeatCount = .infinity
        renk.add(yavas, forKey: "yavasTur") // sonra eklenen, başlayınca öncekini örter

        // Parlaklık: hızla belirir, hızlı tur boyunca tam parlak, sonra dinlenmeye iner.
        let isik = CAKeyframeAnimation(keyPath: "opacity")
        isik.values = [0, 1, 1, dinlenme]
        isik.keyTimes = [0, Zaman.belirme / Zaman.oturma, Zaman.hizliTur / Zaman.oturma, 1].map { NSNumber(value: $0) }
        isik.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .linear),
            CAMediaTimingFunction(name: .easeInEaseOut),
        ]
        isik.beginTime = t0
        isik.duration = Zaman.oturma
        isik.fillMode = .backwards
        kok.add(isik, forKey: "isik")

        guard tur == .hale else { return }

        // Hale açılışta biraz küçükten yayla yerine oturur.
        let yay = CASpringAnimation(keyPath: "transform.scale")
        yay.fromValue = 0.97
        yay.toValue = 1
        yay.damping = 14
        yay.stiffness = 170
        yay.beginTime = t0
        yay.duration = yay.settlingDuration
        yay.fillMode = .backwards
        kesit.add(yay, forKey: "yay")

        let nefes = CABasicAnimation(keyPath: "opacity")
        nefes.fromValue = dinlenme
        nefes.toValue = min(dinlenme + 0.2, 1)
        nefes.beginTime = t0 + Zaman.oturma
        nefes.duration = Zaman.nefes / 2
        nefes.autoreverses = true
        nefes.repeatCount = .infinity
        nefes.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        kok.add(nefes, forKey: "nefes")
    }

    func durdur() {
        for katman in [kok, kesit, renk] { katman.removeAllAnimations() }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        kok.opacity = 0
        CATransaction.commit()
    }
}

// Kutunun gölgesi. macOS pencere gölgesi saydam payı ve haleyi de gölgelerdi; bu
// yüzden kapalı. Bu gölge yalnız kutunun dışına düşer (içi yarı saydam zemini
// karartmasın diye kesilir).
final class KutuGolgesi: NSView, KutuyaUyar {
    private let kok = CALayer()
    private let golge = CALayer()
    private let disi = CAShapeLayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        layer = kok
        wantsLayer = true
        golge.shadowColor = CGColor(gray: 0, alpha: 1)
        golge.shadowOpacity = 0.32
        golge.shadowRadius = 18
        golge.shadowOffset = CGSize(width: 0, height: -8)
        disi.fillRule = .evenOdd
        disi.fillColor = CGColor(gray: 0, alpha: 1)
        golge.mask = disi
        kok.addSublayer(golge)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func yerlestir(kutu: NSRect, yaricap: CGFloat) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        golge.frame = kok.bounds
        disi.frame = golge.bounds
        let sekil = CGPath(roundedRect: kutu, cornerWidth: yaricap, cornerHeight: yaricap, transform: nil)
        golge.shadowPath = sekil
        let yol = CGMutablePath()
        yol.addRect(golge.bounds)
        yol.addPath(sekil)
        disi.path = yol
        CATransaction.commit()
    }
}
