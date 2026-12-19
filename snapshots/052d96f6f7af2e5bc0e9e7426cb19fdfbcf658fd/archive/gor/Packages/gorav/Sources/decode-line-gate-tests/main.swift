// decode-line-gate-tests/main.swift
// The M1a decode line: once per open, and the four reason states, one test each.
// Uses: Foundation, GorAVCore
// Engine: gorav
import Foundation
import GorAVCore

var passed = 0, failed = 0
func check(_ l: String, _ ok: Bool, _ d: String = "") { if ok { passed += 1 } else { failed += 1; print("FAIL \(l) \(d)") } }

// The one-shot rule: the line belongs to an open, not to a frame.
var g = GorAVDecodeLine.Gate()
check("gate.fresh", g.hasEmitted == false)
check("gate.first", g.take() == true)
var taken = 0
for _ in 0..<1000 { if g.take() { taken += 1 } }
check("gate.repeatedFrames", taken == 0, "\(taken)")
g.rearm()
check("gate.rearm", g.hasEmitted == false && g.take() == true)
check("gate.reopenOnce", g.take() == false)

// The four states, one test each, driven by receipt-shaped values rather than by grep.
// attempted / fallbackArmed / fallbackReason are the receipt fields the call site passes.
let s1 = GorAVDecodeLine.line(zeroCopy: true, attempted: true, fallbackArmed: false, recordedReason: nil)
check("state1.zeroCopy", s1 == "[gorav] decode vt zero-copy=yes reason=none", s1)
let s2 = GorAVDecodeLine.line(zeroCopy: false, attempted: true, fallbackArmed: true,
                              recordedReason: "vt-native-payload-refused")
check("state2.recordedReason", s2 == "[gorav] decode vt zero-copy=no reason=vt-native-payload-refused", s2)
let s3 = GorAVDecodeLine.line(zeroCopy: false, attempted: true, fallbackArmed: false, recordedReason: nil)
check("state3.attemptedNoReason", s3 == "[gorav] decode vt zero-copy=no reason=unknown", s3)
let s4 = GorAVDecodeLine.line(zeroCopy: false, attempted: false, fallbackArmed: false, recordedReason: nil)
check("state4.neverAttempted", s4 == "[gorav] decode vt zero-copy=no reason=none", s4)
// fallbackArmed alone is evidence of a hardware failure even when attempted is not set.
let s5 = GorAVDecodeLine.line(zeroCopy: false, attempted: false, fallbackArmed: true, recordedReason: nil)
check("state5.fallbackArmedAlone", s5 == "[gorav] decode vt zero-copy=no reason=unknown", s5)
// A recorded reason wins over both flags: it is the specific evidence.
let s6 = GorAVDecodeLine.line(zeroCopy: false, attempted: false, fallbackArmed: false,
                              recordedReason: "vt-unavailable-platform")
check("state6.reasonWins", s6 == "[gorav] decode vt zero-copy=no reason=vt-unavailable-platform", s6)
// The regression the review found: a plain software file must never claim a fallback.
check("plainSoftware.notUnknown", s4 != s3)
// Secondary only: the call site passes receipt evidence, never the environment arming flag.
let here = URL(fileURLWithPath: #filePath)
let root = here.deletingLastPathComponent().deletingLastPathComponent()
let dec = (try? String(contentsOf: root.appendingPathComponent("GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift"), encoding: .utf8)) ?? ""
check("wiring.read", !dec.isEmpty)
check("wiring.passesAttempted", dec.contains("attempted: self.l3HW?.receipt.attempted ?? false"))
check("wiring.passesFallbackArmed", dec.contains("fallbackArmed: self.l3HW?.receipt.fallbackArmed ?? false"))
check("wiring.noEnvironmentFlag", !dec.contains("zeroCopyArmed ?? false) ||"))

// The attach-result fallback, by value, one row per meaning the receipt defines
// (attachResult: 0 attached, -1 device create failed, -2 unsupported platform).
check("reason.recordedWins", GorAVDecodeLine.reason(recorded: "vt-native-payload-refused", attachResult: -2)
      == "vt-native-payload-refused")
check("reason.unsupportedPlatform", GorAVDecodeLine.reason(recorded: nil, attachResult: -2)
      == "vt-unavailable-platform")
check("reason.attached", GorAVDecodeLine.reason(recorded: nil, attachResult: 0) == nil)
check("reason.deviceCreateFailed", GorAVDecodeLine.reason(recorded: nil, attachResult: -1) == nil)
check("reason.noReceipt", GorAVDecodeLine.reason(recorded: nil, attachResult: nil) == nil)
// What those mean in the line: -2 names the cause, -1 stays honestly unnamed.
let platformLine = GorAVDecodeLine.line(zeroCopy: false, attempted: true, fallbackArmed: false,
                                        recordedReason: GorAVDecodeLine.reason(recorded: nil, attachResult: -2))
check("platform.line", platformLine == "[gorav] decode vt zero-copy=no reason=vt-unavailable-platform", platformLine)
let failedLine = GorAVDecodeLine.line(zeroCopy: false, attempted: true, fallbackArmed: false,
                                      recordedReason: GorAVDecodeLine.reason(recorded: nil, attachResult: -1))
check("failed.line", failedLine == "[gorav] decode vt zero-copy=no reason=unknown", failedLine)
// The receipt fields are read, never written.
check("wiring.passesAttachResult", dec.contains("attachResult: self.l3HW?.receipt.attachResult"))
// The receipt is written elsewhere in the decoder already; what matters here is that the line
// reads it and that this call site adds no write of its own.
check("wiring.lineAddsNoReceiptWrite", !dec.contains("GorAVDecodeLine.line(\n") || !dec.contains("receipt.fallbackReason = GorAVDecodeLine"))

print("decode-line-gate-tests: \(passed) PASS, \(failed) FAIL")
exit(failed == 0 ? 0 : 1)
