// Sağ ⌘'i klavyede olmayan F18 tuşuna çevirir; kutu F18 kısayoluyla açılır.
// Böylece tek tuşla açılır ama tuşları dinlemek için izin gerekmez. Sol ⌘ olduğu
// gibi kalır. Bu, `hidutil property --set '{"UserKeyMapping":…}'` ile aynıdır:
// oturum boyunca geçerlidir, yeniden başlayınca silinir; uygulama her açılışta kurar.
// Var olan başka eşlemelere dokunulmaz.

import Foundation
import IOKit.hid

enum Eslem {
    private static let anahtar = "UserKeyMapping" as CFString
    private static let kaynak = "HIDKeyboardModifierMappingSrc"
    private static let hedef = "HIDKeyboardModifierMappingDst"
    private static let sagCmd: UInt64 = 0x7_0000_00E7
    private static let f18: UInt64 = 0x7_0000_006D

    static func kur() {
        var liste = eslemeler().filter { sayi($0[kaynak]) != sagCmd }
        liste.append([kaynak: sagCmd, hedef: f18])
        yaz(liste)
    }

    static func kaldir() {
        yaz(eslemeler().filter { !(sayi($0[kaynak]) == sagCmd && sayi($0[hedef]) == f18) })
    }

    private static func istemci() -> IOHIDEventSystemClient {
        IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
    }

    private static func eslemeler() -> [[String: Any]] {
        IOHIDEventSystemClientCopyProperty(istemci(), anahtar) as? [[String: Any]] ?? []
    }

    private static func yaz(_ liste: [[String: Any]]) {
        IOHIDEventSystemClientSetProperty(istemci(), anahtar, liste as CFArray)
    }

    private static func sayi(_ deger: Any?) -> UInt64? {
        (deger as? NSNumber)?.uint64Value
    }
}
