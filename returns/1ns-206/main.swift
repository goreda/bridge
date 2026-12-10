import Foundation
import GorAVSubtitles

// 1ns-206 host: CONF-global-embeddedfonts policy on SubtitleAutoLoad.
// Pure checks, no I/O. Prints PASS/FAIL per check; exit 0 when all pass.

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "PASS: \(name)" : "FAIL: \(name)")
    if !ok { failures += 1 }
}

let names = ["fontA.ttf", "fontB.otf"]

let onResult = SubtitleAutoLoad.fontAttachments(names, embeddedFonts: true)
check("embeddedFonts YES: every attachment available", onResult == [.available(name: "fontA.ttf"), .available(name: "fontB.otf")])

let offResult = SubtitleAutoLoad.fontAttachments(names, embeddedFonts: false)
check("embeddedFonts NO: every attachment refused with the typed reason",
      offResult == [.refused(name: "fontA.ttf", reason: .embeddedFontsDisabled),
                    .refused(name: "fontB.otf", reason: .embeddedFontsDisabled)])

check("NO yields no available case at all", !offResult.contains { if case .available = $0 { return true }; return false })

check("empty attachment list -> empty result", SubtitleAutoLoad.fontAttachments([], embeddedFonts: true).isEmpty
      && SubtitleAutoLoad.fontAttachments([], embeddedFonts: false).isEmpty)

let pathy = "a/b/c.ttf"
let echo = SubtitleAutoLoad.fontAttachments([pathy], embeddedFonts: true)
check("names echoed verbatim, never resolved into paths", echo == [.available(name: pathy)])

let order = SubtitleAutoLoad.fontAttachments(["z.ttf", "a.ttf", "m.ttf"], embeddedFonts: true)
check("input order preserved (no sorting)", order == [.available(name: "z.ttf"), .available(name: "a.ttf"), .available(name: "m.ttf")])

print(failures == 0 ? "ALL_CHECKS_PASS" : "FAILURES=\(failures)")
exit(failures == 0 ? 0 : 1)
