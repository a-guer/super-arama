// Super Arama: kısayol tuşu ekranın ortasında uygulama ve dosya araması açar.
// Dock'ta ve menü çubuğunda görünmez. Varsayılan kısayol sağ ⌘'e tek başına basıp
// bırakmak (GNOME'daki Super gibi): sağ ⌘ F18'e çevrilir (Eslem.swift), kısayol
// F18'dir; izin gerekmez. Değiştirmek için:
//   defaults write me.guer.super-arama kisayol opt+space   (cmd, opt, ctrl, shift + space)
// Bu durumda sağ ⌘ yine ⌘ olur.
//
// Super Arama Finder'dan ya da Spotlight'tan açılınca ayarlar gelir; bu kullanıcıya
// kurulu değilse kurmayı önerir.
//
// Deneme için:
//   "Super Arama" --ara ayar          uygulama aramasının sonucunu yazar ve çıkar
//   "Super Arama" --goster "f rapor"  kutuyu bu yazıyla açık başlatır
//   … --goster "not" --resim a.png     bir saniye sonra kutunun durumunu yazar ve çıkar;
//                                      kutu görünmez açılır (test/test.sh bunu kullanır)
//   "Super Arama" --ayarlar            ayarlar penceresiyle başlatır
//   "Super Arama" --eslemeyi-kaldir    sağ ⌘'i geri ⌘ yapar ve çıkar (kaldir.sh)
//   "Super Arama" --ilk-kurulum        kurulu değilse sormadan kurar, kuruluysa başlatır
//
// Homebrew (Keceli Mağaza) /Applications'a kurar; kullanıcı ilk kez açınca uygulama
// kendini sormadan kurar (Applications klasöründeyse). Homebrew'un kurulum sonrası
// adımları korumalı alanda koştuğu için uygulamayı kendisi açamaz.

import AppKit
import Carbon.HIToolbox

let kimlik = "me.guer.super-arama"
let ayarlarBildirimi = Notification.Name("\(kimlik).ayarlar")
let baslaticiYolu = NSHomeDirectory() + "/Library/LaunchAgents/\(kimlik).plist"

UserDefaults.standard.register(defaults: [Isilti.ayarAnahtari: true])

final class Temsilci: NSObject, NSApplicationDelegate {
    private let dizin = UygulamaDizini()
    private lazy var kutu = Kutu(dizin: dizin)
    private lazy var ayarlar = Ayarlar(dizin: dizin)
    private var kisayol: EventHotKeyRef?
    private var gozcu: PaketGozcusu?

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = kutu
        if ProcessInfo.processInfo.environment["SUPER_ARAMA_AJAN"] != nil {
            gozcu = PaketGozcusu { [weak self] in self?.paketGitti() }
        }
        let deneme = CommandLine.arguments.contains("--resim")
        if deneme { kutu.gorunmez = true } else { kisayoluKur() }

        DistributedNotificationCenter.default().addObserver(forName: ayarlarBildirimi, object: nil, queue: .main) {
            [weak self] _ in self?.ayarlar.goster()
        }
        if UserDefaults.standard.bool(forKey: "ayarlariAc") || CommandLine.arguments.contains("--ayarlar") {
            UserDefaults.standard.removeObject(forKey: "ayarlariAc")
            ayarlar.goster()
        }

        if let i = CommandLine.arguments.firstIndex(of: "--goster") {
            kutu.ac()
            if CommandLine.arguments.indices.contains(i + 1) {
                kutu.yaz(CommandLine.arguments[i + 1])
            }
        }
        if deneme, let i = CommandLine.arguments.firstIndex(of: "--resim"), CommandLine.arguments.indices.contains(i + 1) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.kutu.resim(CommandLine.arguments[i + 1])
                exit(0)
            }
        }
    }

    // Paket taşındı ya da silindi (brew upgrade / uninstall): sağ ⌘ geri ⌘ olur ve
    // uygulama çıkar. Yeni paket aynı yere gelince launchd yeni sürümü başlatır
    // (başlatıcıdaki PathState); gelmezse bir daha başlamaz. Yeni sürüm eşlemeyi
    // yeniden kurar.
    private func paketGitti() {
        if UserDefaults.standard.string(forKey: "kisayol") ?? "sag-cmd" == "sag-cmd" { Eslem.kaldir() }
        exit(0)
    }

    // Uygulama çalışırken Finder'dan, Launchpad'den ya da Spotlight'tan açılınca
    // macOS yeni kopya başlatmaz, çalışana bunu gönderir.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        ayarlar.goster()
        return false
    }

    private func kisayoluKur() {
        Self.olayIsleyicisiniKur(self)
        let secim = UserDefaults.standard.string(forKey: "kisayol") ?? "sag-cmd"
        if secim == "sag-cmd" {
            Eslem.kur()
            kisayoluKaydet(tus: kVK_F18, degistirici: 0, ad: "sağ ⌘ (F18)")
        } else {
            Eslem.kaldir()
            kisayoluKaydet(secim)
        }
    }

    private static func olayIsleyicisiniKur(_ temsilci: Temsilci) {
        var tur = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, veri in
            let temsilci = Unmanaged<Temsilci>.fromOpaque(veri!).takeUnretainedValue()
            DispatchQueue.main.async { temsilci.kutu.degistir() }
            return noErr
        }, 1, &tur, Unmanaged.passUnretained(temsilci).toOpaque(), nil)
    }

    // Carbon kısayolu izin istemez ve hangi uygulama öndeyken basılırsa basılsın gelir.
    private func kisayoluKaydet(_ metin: String) {
        var degistirici: UInt32 = 0
        for parca in metin.lowercased().split(separator: "+").dropLast() {
            switch parca {
            case "cmd": degistirici |= UInt32(cmdKey)
            case "opt", "alt": degistirici |= UInt32(optionKey)
            case "ctrl": degistirici |= UInt32(controlKey)
            case "shift": degistirici |= UInt32(shiftKey)
            default: break
            }
        }
        kisayoluKaydet(tus: kVK_Space, degistirici: degistirici, ad: metin)
    }

    private func kisayoluKaydet(tus: Int, degistirici: UInt32, ad: String) {
        let kimlik = EventHotKeyID(signature: OSType(0x5341_5241), id: 1) // "SARA"
        let durum = RegisterEventHotKey(UInt32(tus), degistirici, kimlik,
                                        GetApplicationEventTarget(), 0, &kisayol)
        if durum != noErr {
            FileHandle.standardError.write("Kısayol \(ad) alınamadı (\(durum)); başka bir uygulama kullanıyor olabilir.\n".data(using: .utf8)!)
        }
    }
}

// Uygulamanın kendi paketini izler; paket yerinden gidince haber verir.
final class PaketGozcusu {
    private var kaynaklar: [DispatchSourceFileSystemObject] = []

    init(gitti: @escaping () -> Void) {
        // Paket klasörü bütün olarak taşınınca klasör, tek tek silinince çalıştırılabilir
        // dosya haber verir.
        for yol in [Bundle.main.bundlePath, Bundle.main.executablePath].compactMap({ $0 }) {
            let fd = open(yol, O_EVTONLY)
            guard fd >= 0 else { continue }
            let kaynak = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: fd, eventMask: [.delete, .rename, .revoke], queue: .main)
            kaynak.setEventHandler(handler: gitti)
            kaynak.setCancelHandler { close(fd) }
            kaynak.resume()
            kaynaklar.append(kaynak)
        }
    }
}

if CommandLine.arguments.contains("--eslemeyi-kaldir") {
    Eslem.kaldir()
    exit(0)
}

if CommandLine.arguments.contains("--ilk-kurulum") {
    ilkKurulum()
}

if let i = CommandLine.arguments.firstIndex(of: "--ara") {
    let dizin = UygulamaDizini()
    dizin.yenile {
        let kelimeler = CommandLine.arguments[(i + 1)...].map { $0 }
        for sonuc in dizin.ara(kelimeler, enCok: 6) {
            print("\(sonuc.ad)\t\(sonuc.yol)")
        }
        exit(0)
    }
    RunLoop.main.run()
}

// Ağ engeli kur.sh'in kurduğu başlatıcıyla (sandbox-exec) gelir. Başka yoldan
// açılırsa (Finder, Spotlight, macOS'un "Çık ve Yeniden Aç"ı) engelsiz çalışmaz:
// çalışan kopyaya ayarları göstermesini söyler ya da başlatıcıyı ayarlar açılacak
// şekilde uyandırır, sonra kapanır. Bu kullanıcıda başlatıcı yoksa (ör. başka bir
// kullanıcının ~/Applications'ındaki kopya açıldı) kurmayı önerir.
let denemeKipi = ["--goster", "--resim", "--ayarlar"].contains(where: CommandLine.arguments.contains)
if !denemeKipi, ProcessInfo.processInfo.environment["SUPER_ARAMA_AJAN"] == nil {
    let calisan = NSRunningApplication.runningApplications(withBundleIdentifier: kimlik)
        .contains { $0.processIdentifier != getpid() }
    if calisan {
        DistributedNotificationCenter.default().postNotificationName(
            ayarlarBildirimi, object: nil, userInfo: nil, deliverImmediately: true)
        RunLoop.current.run(until: Date().addingTimeInterval(0.3)) // bildirim yola çıksın
        exit(0)
    }
    UserDefaults.standard.set(true, forKey: "ayarlariAc")
    if launchctl(["kickstart", "gui/\(getuid())/\(kimlik)"]) == 0 { exit(0) }
    UserDefaults.standard.removeObject(forKey: "ayarlariAc")
    // Bir Applications klasörüne kurulmuş (Homebrew, elle sürükleme): açmak kurmak demek.
    let uygulamaKlasorleri = ["/Applications/", NSHomeDirectory() + "/Applications/"]
    if uygulamaKlasorleri.contains(where: Bundle.main.bundlePath.hasPrefix) { ilkKurulum() }
    kurulumuOner()
}

// Başlatıcı zaten bu pakete bakıyorsa yalnız başlatır, yoksa sormadan kurar ve haber verir.
func ilkKurulum() -> Never {
    let kayitli = (NSDictionary(contentsOfFile: baslaticiYolu)?["ProgramArguments"] as? [String])?.last
    if let kayitli, let bu = Bundle.main.executablePath,
       URL(fileURLWithPath: kayitli).standardizedFileURL == URL(fileURLWithPath: bu).standardizedFileURL {
        let alan = "gui/\(getuid())"
        if launchctl(["kickstart", "\(alan)/\(kimlik)"]) != 0 { // yüklü değilse önce yükle
            _ = launchctl(["bootstrap", alan, baslaticiYolu])
        }
        exit(0)
    }
    NSApplication.shared.setActivationPolicy(.accessory)
    kurVeBildir()
}

@discardableResult
func launchctl(_ argumanlar: [String]) -> Int32 {
    let islem = Process()
    islem.executableURL = URL(fileURLWithPath: "/bin/launchctl")
    islem.arguments = argumanlar
    islem.standardOutput = FileHandle.nullDevice
    islem.standardError = FileHandle.nullDevice
    guard (try? islem.run()) != nil else { return -1 }
    islem.waitUntilExit()
    return islem.terminationStatus
}

// Kurulu değilken Finder'dan ya da Spotlight'tan açıldı: sorar, sonra kurar.
func kurulumuOner() -> Never {
    NSApplication.shared.setActivationPolicy(.accessory)
    NSApplication.shared.activate()

    let soru = NSAlert()
    soru.messageText = "Super Arama bu kullanıcıya kurulu değil"
    soru.informativeText = """
        Kurulunca her girişte başlar; arama kutusunu sağ ⌘ tuşuna basıp bırakarak \
        açarsınız. Yalnızca bu kullanıcıya kurulur, yönetici şifresi gerekmez.
        """
    soru.addButton(withTitle: "Kur")
    soru.addButton(withTitle: "Vazgeç")
    guard soru.runModal() == .alertFirstButtonReturn else { exit(0) }
    kurVeBildir()
}

// Uygulama paketindeki kur.sh'i (derle.sh koyar) bu paketi kaynak vererek çalıştırır;
// paket bir Applications klasöründeyse kur.sh onu yerinde kurar.
func kurVeBildir() -> Never {
    let kur = Process()
    let cikti = Pipe()
    kur.executableURL = URL(fileURLWithPath: "/bin/bash")
    kur.arguments = [Bundle.main.path(forResource: "kur", ofType: "sh") ?? ""]
    var ortam = ProcessInfo.processInfo.environment
    ortam["SUPER_ARAMA_KAYNAK"] = Bundle.main.bundlePath
    kur.environment = ortam
    kur.standardOutput = cikti
    kur.standardError = cikti
    var yazi = ""
    if (try? kur.run()) != nil {
        yazi = String(decoding: cikti.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        kur.waitUntilExit()
    }
    let basarili = kur.terminationStatus == 0 && !kur.isRunning

    NSApplication.shared.activate()
    let sonuc = NSAlert()
    if basarili {
        sonuc.messageText = "Super Arama kuruldu"
        sonuc.informativeText = "Arama kutusunu açmak için sağ ⌘ tuşuna basıp bırakın. Ayarlar için Super Arama'yı yeniden açın."
    } else {
        sonuc.alertStyle = .warning
        sonuc.messageText = "Super Arama kurulamadı"
        sonuc.informativeText = String(yazi.suffix(600))
    }
    sonuc.runModal()
    exit(basarili ? 0 : 1)
}

let uygulama = NSApplication.shared
let temsilci = Temsilci()
uygulama.delegate = temsilci
uygulama.setActivationPolicy(.accessory)
uygulama.run()
