import Foundation
var fails = 0
func req(_ c: Bool, _ m: String) { if !c { fails += 1; print("FAIL", m) } }
for m in ["top-left", "top-right", "bottom-left", "bottom-right", "center"] {
    req(PipWindowMenuGate.acts(mode: m, pictureInPictureActive: true), "\(m) acts in pip")
    req(PipWindowMenuGate.acts(mode: m, pictureInPictureActive: false), "\(m) acts outside pip")
}
for m in ["zoom", "fill"] { req(!PipWindowMenuGate.acts(mode: m, pictureInPictureActive: true), "\(m) is dimmed in pip (no pip meaning)") }
for m in ["smaller", "larger"] { req(PipWindowMenuGate.acts(mode: m, pictureInPictureActive: true), "\(m) resizes the pip window") }
for m in ["zoom", "fill", "smaller", "larger"] { req(PipWindowMenuGate.acts(mode: m, pictureInPictureActive: false), "\(m) acts outside pip") }
for m in ["", "Zoom", "TOP-LEFT", "left", "zoom "] { req(!PipWindowMenuGate.acts(mode: m, pictureInPictureActive: false) && !PipWindowMenuGate.acts(mode: m, pictureInPictureActive: true), "unknown mode '\(m)' never acts") }
print(fails == 0 ? "OK" : "FAILED \(fails)"); exit(fails == 0 ? 0 : 1)
