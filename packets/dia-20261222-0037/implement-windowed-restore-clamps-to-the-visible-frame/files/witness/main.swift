// The witness for implement-windowed-restore-clamps-to-the-visible-frame: it compiles the candidate's clamp (the only
// code outside the file's AppKit guard) against a stub WindowFrame and prints one PASS/FAIL line per check.
import Foundation

let visible = WindowFrame(x: 0, y: 0, width: 1920, height: 1080)
var fails = 0
func line(_ name: String, _ ok: Bool, _ detail: String) {
    if !ok { fails += 1 }
    print("\(ok ? "PASS" : "FAIL") \(name) \(detail)")
}

func inside(_ f: WindowFrame, _ v: WindowFrame) -> Bool {
    f.width <= v.width && f.height <= v.height &&
    f.x >= v.x && f.y >= v.y && f.x + f.width <= v.x + v.width && f.y + f.height <= v.y + v.height
}

let saved = [
    WindowFrame(x: 100, y: 100, width: 800, height: 2000),   // taller than the screen
    WindowFrame(x: 1900, y: -300, width: 800, height: 600),  // off the right edge and above the top
    WindowFrame(x: 0, y: 0, width: 3000, height: 2000),      // bigger than the screen in both axes
    WindowFrame(x: -200, y: -100, width: 800, height: 600),  // off the left edge and below the bottom
]
var outside: [String] = []
for s in saved where !inside(clampedRestore(s, visible: visible), visible) {
    outside.append("\(s)")
}
line("adds-restore-fits-inside-the-visible-frame", outside.isEmpty,
     outside.isEmpty ? "four saved frames, all restored inside" : "outside: \(outside.joined(separator: ","))")

let fitting = WindowFrame(x: 100, y: 100, width: 800, height: 600)
let got = clampedRestore(fitting, visible: visible)
line("adds-restore-keeps-a-fitting-frame-unchanged", got == fitting, "got \(got) want \(fitting)")

exit(fails == 0 ? 0 : 1)
