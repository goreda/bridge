import Foundation
import GorAVPlaybackCore

// hud-state-tests (P29-HUD, DR-0020, lane c): Linux witness replaying the
// golden vectors (hud-vectors.json, formula-derived from photon-hud.lua
// v2.2.17; gor lane re-derives from the authoritative LuaJIT) against
// HUDStateModel. The compared output is the exact gor-osd payload string,
// which also asserts the section-id prefix contract (a Swift click handler
// reads those prefixes, so the builders must stay byte-exact).

var pass = 0, fail = 0
func check(_ name: String, _ cond: Bool) {
    if cond { pass += 1 } else { fail += 1; print("FAIL \(name)") }
}

let url = URL(fileURLWithPath: "Sources/hud-state-tests/hud-vectors.json")
guard let data = try? Data(contentsOf: url),
      let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let vectors = root["vectors"] as? [[String: Any]] else {
    print("FAIL vectors-unreadable"); exit(1)
}

// --- fixture pin (2026-12-14) ------------------------------------------------
// The golden is only a golden when it is the pinned photon-hud.lua's own output.
// hud-fixture.json names the subject (goreda/instinct, ref mac-source-sync-20261103,
// archive/gor/Resources/vendor/mpv/scripts/photon-hud.lua) and its sha256. The Lua
// is not shipped in this repo, so this witness verifies what it can offline - the
// golden's `source` sha against the pin - and, when the Lua is actually present
// under GORAV_HUD_DIR (or HUD_DIR), that file's sha256 and line count. Anything it
// cannot verify is reported as NOT_RUN rc 2, never as a pass: a witness that cannot
// check the pin must not print green over it.
var pinUnverified: [String] = []

func sha256Hex(_ message: [UInt8]) -> String {
    let k: [UInt32] = [
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2]
    var h: [UInt32] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                       0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
    var data = message
    let bitLen = UInt64(message.count) * 8
    data.append(0x80)
    while data.count % 64 != 56 { data.append(0) }
    for i in (0..<8).reversed() { data.append(UInt8((bitLen >> (UInt64(i) * 8)) & 0xff)) }
    func rotr(_ x: UInt32, _ n: UInt32) -> UInt32 { (x >> n) | (x << (32 - n)) }
    var w = [UInt32](repeating: 0, count: 64)
    var chunk = 0
    while chunk < data.count {
        for i in 0..<16 {
            let j = chunk + i * 4
            w[i] = (UInt32(data[j]) << 24) | (UInt32(data[j + 1]) << 16)
                 | (UInt32(data[j + 2]) << 8) | UInt32(data[j + 3])
        }
        for i in 16..<64 {
            let s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3)
            let s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10)
            w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
        }
        var a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7]
        for i in 0..<64 {
            let s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)
            let ch = (e & f) ^ (~e & g)
            let t1 = hh &+ s1 &+ ch &+ k[i] &+ w[i]
            let s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)
            let maj = (a & b) ^ (a & c) ^ (b & c)
            let t2 = s0 &+ maj
            hh = g; g = f; f = e; e = d &+ t1; d = c; c = b; b = a; a = t1 &+ t2
        }
        h[0] = h[0] &+ a; h[1] = h[1] &+ b; h[2] = h[2] &+ c; h[3] = h[3] &+ d
        h[4] = h[4] &+ e; h[5] = h[5] &+ f; h[6] = h[6] &+ g; h[7] = h[7] &+ hh
        chunk += 64
    }
    return h.map { String(format: "%08x", $0) }.joined()
}

let pinPath = "Sources/hud-state-tests/hud-fixture.json"
var pinSha: String? = nil
var pinLines: Int? = nil
if let pinData = FileManager.default.contents(atPath: pinPath),
   let pin = (try? JSONSerialization.jsonObject(with: pinData)) as? [String: Any],
   let sha = pin["sha256"] as? String {
    pinSha = sha
    pinLines = (pin["lines"] as? NSNumber)?.intValue
    let source = (root["source"] as? String) ?? ""
    if !source.lowercased().contains(sha.lowercased()) {
        pinUnverified.append("golden source does not name the pin in \(pinPath); golden says \(source.prefix(90))")
    }
} else {
    pinUnverified.append("pin file unreadable: \(pinPath)")
}
if let pinSha {
    let env = ProcessInfo.processInfo.environment
    if let hudDir = env["GORAV_HUD_DIR"] ?? env["HUD_DIR"] {
        let subject = hudDir + "/photon-hud.lua"
        if let raw = FileManager.default.contents(atPath: subject) {
            let bytes = [UInt8](raw)
            let have = sha256Hex(bytes)
            if have != pinSha {
                pinUnverified.append("subject sha mismatch at \(subject): have \(have.prefix(20)) want \(pinSha.prefix(20))")
            }
            if let want = pinLines {
                let haveLines = bytes.reduce(0) { $1 == 10 ? $0 + 1 : $0 }
                if haveLines != want {
                    pinUnverified.append("subject line count differs at \(subject): have \(haveLines) want \(want)")
                }
            }
        } else {
            pinUnverified.append("pinned subject not found: \(subject)")
        }
    } else {
        pinUnverified.append("pinned subject not available: set GORAV_HUD_DIR to the directory holding photon-hud.lua (pin sha \(pinSha.prefix(20)))")
    }
}

func sample(_ step: [String: Any]) -> HUDSubsystemSample {
    var fields: [String: String] = [:]
    for (k, v) in (step["fields"] as? [String: Any]) ?? [:] {
        if let sv = v as? String { fields[k] = sv }
    }
    return HUDSubsystemSample(fields: fields)
}

func bright(_ step: [String: Any]) -> HUDBrightSnapshot {
    let f = step["fields"] as? [String: Any] ?? [:]
    var b = HUDBrightSnapshot()
    b.active = f["active"] as? Bool ?? false
    b.backlight = (f["backlight"] as? NSNumber)?.doubleValue
    b.inertiaMode = f["inertia_mode"] as? String ?? "n/a"
    b.isCut = f["is_cut"] as? Bool ?? false
    b.ambientLevel = (f["ambient_level"] as? NSNumber)?.doubleValue
    b.ambientWindowOpen = f["ambient_window_open"] as? Bool ?? false
    b.ambientSource = f["ambient_source"] as? String ?? "n/a"
    b.ambientLux = (f["ambient_lux"] as? NSNumber)?.doubleValue
    b.ambientFace = (f["ambient_face"] as? NSNumber)?.doubleValue
    b.ambientRoom = (f["ambient_room"] as? NSNumber)?.doubleValue
    return b
}

var vectorCount = 0, comparedDraws = 0
for vector in vectors {
    let name = vector["name"] as? String ?? "?"
    guard let steps = vector["steps"] as? [[String: Any]] else { check("\(name).steps", false); continue }
    var model = HUDStateModel()
    var ok = true
    for (i, step) in steps.enumerated() {
        let op = step["op"] as? String ?? ""
        let now = Double((step["nowUs"] as? NSNumber)?.int64Value ?? 0) / 1_000_000
        switch op {
        case "hudToggle": model.hudToggle()
        case "setNow": model.setNow(now)
        case "fileLoaded": model.fileLoaded()
        case "grainMeasureStatus": model.grainMeasure(step["value"] as? String ?? "", at: now)
        case "toggleFold": model.toggleFold(step["section"] as? String ?? "")
        case "foldTick":
            model.setNow(now)
            model.foldTick(step["section"] as? String ?? "")
        case "photonHudState": model.applyPhoton(sample(step))
        case "grainHudState": model.applyGrain(sample(step))
        case "chromeHudState": model.applyChrome(sample(step))
        case "negativHudState": model.applyNegativ(sample(step))
        case "sharpHudState": model.applySharp(sample(step))
        case "brightState": model.applyBright(bright(step))
        case "expectWarnings":
            let want = (step["fields"] as? [String]) ?? []
            check("\(name).step\(i).warnings", model.guardState.lastRejected == want)
            if model.guardState.lastRejected != want {
                print("  got \(model.guardState.lastRejected) want \(want)")
            }
            continue
        case "draw":
            let got = model.drawHUD()
            comparedDraws += 1
            let expect = (step["expect"] as? [String: Any]) ?? [:]
            let want = expect["osd"] as? String
            // The script prints no gor-osd line while the HUD is disabled, so an absent
            // payload and an empty payload are the same observation. The tolerance covers
            // absence only: a payload that is present is still compared exactly below.
            let matches = got == want || (got == nil && want == "")
            if !matches {
                ok = false
                print("FAIL \(name).step\(i).osd")
                let g = (got ?? "<nil>").split(separator: "‖", omittingEmptySubsequences: false).map(String.init)
                let w = (want ?? "<nil>").split(separator: "‖", omittingEmptySubsequences: false).map(String.init)
                for j in 0..<max(g.count, w.count) {
                    let gl = j < g.count ? g[j] : "<absent>"
                    let wl = j < w.count ? w[j] : "<absent>"
                    if gl != wl { print("  line \(j):\n    got  \(gl)\n    want \(wl)") }
                }
            }
            continue
        default: ok = false; print("FAIL \(name).step\(i).op \(op)")
        }
    }
    check("\(name).replay", ok)
    vectorCount += 1
}
check("vectors.count", vectorCount == 8)

// Pinned spot-assertions.
// Corrupt rejection: NaN, inf, out-of-domain, and the x10^18 fixed-point junk
// case hold the last good value; warn-once is a data flag, emitted once.
do {
    var m = HUDStateModel()
    m.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "hdr_peak_str": "800", "is_hdr_str": "true"]))
    check("guard.firstAccepted", (m.photonState?["hdr_peak"]).map { "\($0)" } != nil)
    m.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "hdr_peak_str": "1.8e19", "is_hdr_str": "true"]))
    check("guard.fixedPointJunkRejected", m.guardState.lastRejected == ["photon.hdr_peak"])
    m.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "hdr_peak_str": "1.8e19", "is_hdr_str": "true"]))
    check("guard.warnOnce", m.guardState.lastRejected.isEmpty)
    m.hudToggle()
    let osd = m.drawHUD() ?? ""
    check("guard.holdsLastGood", osd.contains("peak: 800 nit"))
}
// sdr_gamma domain: -1.875 is valid (the v14 correction), -7.6 is not.
do {
    var m = HUDStateModel()
    m.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "sdr_gamma_str": "-1.875"]))
    check("guard.gammaNegativeOk", m.guardState.lastRejected.isEmpty)
    m.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "sdr_gamma_str": "-7.6"]))
    check("guard.gammaOutOfDomain", m.guardState.lastRejected == ["photon.sdr_gamma"])
}
// Empty string is "no value yet": silent fallback, no corrupt warn.
do {
    var m = HUDStateModel()
    m.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "scene_smooth_peak_str": ""]))
    check("guard.emptySilent", m.guardState.lastRejected.isEmpty)
}
// Fold defaults: chrome/negativ closed, the rest open.
do {
    let m = HUDStateModel()
    check("fold.defaults", m.fold["chrome"]?.revealed == 0 && m.fold["negativ"]?.revealed == 0
          && m.fold["photon"]?.revealed == .infinity && m.fold["bright"]?.revealed == .infinity
          && m.fold["sharp"]?.revealed == .infinity && m.fold["grain"]?.revealed == .infinity)
}
// Nil bright backlight means "engine has not published yet" -> waiting, not off.
do {
    var m = HUDStateModel()
    var b = HUDBrightSnapshot()
    b.active = true
    m.applyBright(b)
    m.hudToggle()
    check("bright.nilIsWaiting", (m.drawHUD() ?? "").contains("feed: waiting"))
}

// Writer/reader cell-type parity: photon ring and rlevel are stored as .optNum
// (the value may legitimately be absent) and the SDR branch reads them with the
// .num-only accessor, so a present value renders as zero. Both directions are
// pinned here: a present value must read through, an absent one keeps the default.
do {
    var m = HUDStateModel()
    m.applyPhoton(HUDSubsystemSample(fields: [
        "enabled_str": "true", "is_hdr_str": "false", "is_live_str": "false",
        "scene_has_feed_str": "true", "scene_smooth_peak_str": "0.72",
        "scene_smooth_contrast_str": "0.31", "scene_smooth_noise_str": "0.12",
        "scene_motion_str": "0.05", "sdr_pbs_str": "100", "sdr_neutral_str": "100",
        "sdr_vel_str": "0.5", "sdr_gamma_str": "2.4",
        "ring_str": "12.3", "rlevel_str": "0.44",
    ]))
    m.hudToggle()
    let osd = m.drawHUD() ?? ""
    check("photon.ringPresentReadsValue", osd.contains("ring: 12.3 (lvl 0.44)"))
    if !osd.contains("ring: 12.3 (lvl 0.44)") {
        for line in osd.split(separator: "\u{2016}", omittingEmptySubsequences: false) where line.contains("ring:") {
            print("  got \(line)")
        }
    }
}
do {
    var m = HUDStateModel()
    m.applyPhoton(HUDSubsystemSample(fields: [
        "enabled_str": "true", "is_hdr_str": "false", "is_live_str": "false",
        "sdr_pbs_str": "100", "sdr_neutral_str": "100", "sdr_gamma_str": "2.4",
    ]))
    m.hudToggle()
    check("photon.ringAbsentKeepsDefault", (m.drawHUD() ?? "").contains("ring: 0.0 (lvl 0.00)"))
}

print("FINAL pass=\(pass) fail=\(fail) (vectors \(vectorCount), compared draws \(comparedDraws))")
for reason in pinUnverified {
    print("NOT_RUN HUD-FIXTURE-PIN \(reason)")
}
if fail > 0 {
    print("HUD-STATE FAIL: \(fail)")
    exit(1)
}
if !pinUnverified.isEmpty {
    print("HUD-STATE NOT_RUN: \(pinUnverified.count) pin leg(s) unverified")
    exit(2)
}
exit(0)
