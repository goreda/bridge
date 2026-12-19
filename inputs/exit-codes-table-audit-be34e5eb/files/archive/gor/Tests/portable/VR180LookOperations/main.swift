// portable/main.swift
// VR180LookOperations portable check: one frame per call, byte parity with VR180LookWire and the former hand-built strings. Byte parity only, not native, not AppKit.
// Uses: Foundation
// Engine: none
import Foundation
func rawNudge(_ y: Double,_ p: Double,_ r: Double) -> String { "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-nudge\",\"\(y)\",\"\(p)\",\"0\",\"\(r)\"]}" }
var sent: [String] = []
let ops = VR180LookOperations(send: { sent.append($0) })
var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
for (a, b, c) in [(0.0, 0.0, 0.0), (0.01745329, -0.5, 1.5), (1e-7, 3.14159, -90), (123456.789, 2.0 / 3.0, 45)] {
    sent = []; ops.nudge(yawRad: a, pitchRad: b, rollRad: c * Double.pi / 180)
    check(sent.count == 1, "nudge sends once \(a)")
    check(sent == [VR180LookWire.nudge(yawRad: a, pitchRad: b, rollRad: c * Double.pi / 180).json], "nudge wire \(a)")
    check(sent == [rawNudge(a, b, c * Double.pi / 180)], "nudge raw string \(a)")
    sent = []; ops.nudgeFov(a)
    check(sent.count == 1, "fov sends once \(a)")
    check(sent == [VR180LookWire.nudgeFov(a).json], "fov wire \(a)")
    check(sent == ["{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-nudge\",\"0\",\"0\",\"\(a)\"]}"], "fov raw string \(a)")
}
// yaw/pitch/roll slots must not be interchangeable
sent = []; ops.nudge(yawRad: 1, pitchRad: 2, rollRad: 3)
check(sent == ["{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-nudge\",\"1.0\",\"2.0\",\"0\",\"3.0\"]}"], "slot order")
print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
