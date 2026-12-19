// ShortcutRoutingTests: which handler owns a player key, against the owner's ruling.
//
// Owner 2026-12-11 02:43: "fn+shift+ö ve ç smooth zoom yapıyor. olması gerektiği gibi.
// shift+ö ve ç kademeli yapıyor. shift+ö ve ç olsun diğerine gerek yok. smooth olsun.
// move için de aynısı geçerli. shift + yön tuşları" and "shift yukarı seek yapıyordu. onu
// option ile değiştir aynı seek atlaması ile. çakışmasın."
//
// The route is extracted from Sources/gor/Controller/Input.swift by extract-route.py, so
// this runs against the shipped decision. The AppKit call sites cannot run on Linux;
// run.py pins them by reading the source.
import Foundation
#if canImport(Glibc)
import Glibc
#endif

func runAll() -> Int {
    var failures = 0
    func check(_ ok: Bool, _ what: String) {
        if ok { print("ok   \(what)") } else { failures += 1; print("FAIL \(what)") }
    }
    func route(_ keyCode: Int, _ characters: String = "", shift: Bool = false,
               option: Bool = false, control: Bool = false, command: Bool = false) -> PlayerKeyRoute {
        PlayerKeyRoute.route(keyCode: keyCode, characters: characters,
                             shift: shift, option: option, control: control, command: command)
    }

    // Smooth move on Shift+arrows. The owner named this chord, and Shift+Up is the one that
    // used to seek, so it is asserted on its own line.
    check(route(126, shift: true) == .motion(x: 0, y: -1, z: 0), "shift+up moves the picture, it does not seek")
    check(route(125, shift: true) == .motion(x: 0, y: 1, z: 0), "shift+down moves the picture")
    check(route(123, shift: true) == .motion(x: -1, y: 0, z: 0), "shift+left moves the picture")
    check(route(124, shift: true) == .motion(x: 1, y: 0, z: 0), "shift+right moves the picture")

    // Smooth zoom on Shift+ö / Shift+ç: the physical comma/period keys, and the typed glyph
    // for layouts that deliver it that way.
    check(route(43, "ö", shift: true) == .motion(x: 0, y: 0, z: 1), "shift+ö zooms in smoothly")
    check(route(47, "ç", shift: true) == .motion(x: 0, y: 0, z: -1), "shift+ç zooms out smoothly")
    check(route(43, "<", shift: true) == .motion(x: 0, y: 0, z: 1), "shift+comma glyph zooms in")
    check(route(47, ">", shift: true) == .motion(x: 0, y: 0, z: -1), "shift+period glyph zooms out")

    // The seek that Shift+Up was doing now lives on Option+Up, with the same jump.
    check(route(126, option: true) == .seek(seconds: 60), "option+up seeks +60, the same jump shift+up had")
    check(route(125, option: true) == .seek(seconds: -60), "option+down seeks -60")
    check(route(126) == .seek(seconds: 60), "plain up still seeks +60")
    check(route(125) == .seek(seconds: -60), "plain down still seeks -60")

    // Untouched neighbours: volume, single-step zoom, and everything that is not gor's.
    check(route(123) == .volume(delta: -0.05), "plain left is still volume down")
    check(route(124) == .volume(delta: 0.05), "plain right is still volume up")
    check(route(24, "=") == .stepZoom(z: 1), "plain = is still one zoom step")
    check(route(27, "-") == .stepZoom(z: -1), "plain - is still one zoom step")
    check(route(36) == .forward, "return is not gor's")

    // The retired fn+shift chords. The Home/End/Page keyCodes a Mac reports for fn+arrow are
    // not in the map any more, so they reach mpv, where Shift+arrows are bound to ignore.
    check(route(115, shift: true) == .forward, "fn+shift+left (Home) is retired, not remapped")
    check(route(119, shift: true) == .forward, "fn+shift+right (End) is retired")
    check(route(116, shift: true) == .forward, "fn+shift+up (Page Up) is retired")
    check(route(121, shift: true) == .forward, "fn+shift+down (Page Down) is retired")

    // Properties, stated once each rather than only as table rows.
    var steppedUnderShift = 0
    var seekUnderShift = 0
    for keyCode in [123, 124, 125, 126, 43, 47, 115, 116, 119, 121] {
        for characters in ["", "ö", "ç", "<", ">", "=", "-"] {
            switch route(keyCode, characters, shift: true) {
            case .stepZoom: steppedUnderShift += 1
            case .seek: seekUnderShift += 1
            default: break
            }
        }
    }
    check(steppedUnderShift == 0, "no Shift chord steps the zoom any more (the retired path cannot come back)")
    check(seekUnderShift == 0, "no Shift chord seeks any more, so the move chord cannot collide with a seek")
    // Option rides along on the arrow volume/seek path exactly as it always did; adding it to a
    // motion chord would take the keys back off the smooth map.
    check(route(43, "ö", shift: true, option: true) == .forward, "shift+option+ö is not a gor chord")

    print(failures == 0 ? "PASS ShortcutRouting checks" : "FAIL ShortcutRouting checks failures=\(failures)")
    return failures
}

@main
struct ShortcutRoutingTests {
    static func main() {
        if runAll() != 0 { exit(1) }
    }
}
