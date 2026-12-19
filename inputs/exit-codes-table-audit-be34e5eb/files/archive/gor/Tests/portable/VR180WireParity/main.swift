// Parity of the REAL production forwarders (BlinkCommandRoute, LookToolsRoute) and wire enums (VR180LookWire,
// VR180LookSerializedWire), extracted verbatim from the product sources by run.sh, against the OLD string builders
// (the oracle, transcribed from the pre-forwarding code). No copied production enum lives in this file.
import Foundation
var fails = 0, n = 0
func eq(_ a: String?, _ b: String?, _ w: String) { n += 1; if a != b { fails += 1; print("MISMATCH", w, a ?? "nil", b ?? "nil") } }
// OLD builders, transcribed from 7526 Camera/BlinkCommandRoute.swift, Stereo/LookToolsRoute.swift, VR180Controller.swift
func oldLids(_ left: Double, _ right: Double, _ uncertain: Bool) -> String { "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-set-lids\",\"\(left)\",\"\(right)\",\"\(uncertain)\"]}" }
func oldSeek(_ seconds: Int, commandHeld: Bool = false) -> String { let seconds = commandHeld ? -abs(seconds) : seconds; return "{\"command\":[\"seek\",\(seconds),\"relative\"]}" }
let oldPlayPause = #"{"command":["cycle","pause"]}"#
func oldPause(_ paused: Bool) -> String { "{\"command\":[\"set_property\",\"pause\",\(paused)]}" }
func oldAnalog(_ on: Bool) -> String { "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-set-blink-analog\",\"\(on)\"]}" }
func oldTools(_ active: Bool) -> String { "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-tools-active\",\"\(active ? "true" : "false")\"]}" }
func oldFit(smooth: Bool = false) -> String { smooth ? #"{"command":["script-message-to","vr180_look","vr180-look-smooth-fit"]}"# : #"{"command":["script-message-to","vr180_look","vr180-look-full-fit"]}"# }
let neutralOrientationArgs = ["0", "0", "135", "0", "0", "0", "0", "0"]
func oldReset() -> String { let args = neutralOrientationArgs.map { "\"\($0)\"" }.joined(separator: ","); return "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-set-orientation\",\(args)],\"request_id\":194}" }
func oldShow(_ text: String) -> String? { guard let data = try? JSONSerialization.data(withJSONObject: ["command": ["show-text", text, 3500]]), let json = String(data: data, encoding: .utf8) else { return nil }; return json }
let ds: [Double] = [0, 1, -1, 0.1, 1.0/3.0, 1e-7, 1e21, -0.0, 0.5, 100]
for l in ds { for r in ds { for u in [true,false] { eq(BlinkCommandRoute.lidsIPC(l, r, u), oldLids(l, r, u), "lids") } } }
eq(BlinkCommandRoute.lidsClearedIPC, oldLids(0.0, 0.0, true), "cleared")
for s in [0, 1, -1, 5, -5, 30, Int.max, Int.min + 1] { for h in [true,false] { eq(BlinkCommandRoute.seekIPC(s, commandHeld: h), oldSeek(s, commandHeld: h), "seek") } }
eq(BlinkCommandRoute.playPauseIPC, oldPlayPause, "pp")
for b in [true,false] { eq(BlinkCommandRoute.pauseIPC(b), oldPause(b), "pause"); eq(BlinkCommandRoute.analogIPC(b), oldAnalog(b), "analog"); eq(LookToolsRoute.toolsActiveJSON(b), oldTools(b), "tools"); eq(LookToolsRoute.fullFitJSON(smooth: b), oldFit(smooth: b), "fit") }
eq(LookToolsRoute.resetOrientationJSON(), oldReset(), "reset")
eq(VR180LookWire.testVRModeReset.json, #"{"command":["set_property","user-data/gor-test-vr-mode",0]}"#, "testvr")
for t in ["hello", "", "a\"b\\c", "caf\u{00e9} \u{1F600}", "line\nbreak", "tab\t", "/slash/"] { eq(VR180LookSerializedWire.showText(t, durationMs: 3500).json, oldShow(t), "show") }
print("cases", n, "fails", fails)
exit(fails == 0 ? 0 : 1)
