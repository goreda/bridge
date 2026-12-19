//
//  main.swift - g4-observation-tests (arch-195b, G4 observation surface)
//
//  Standalone Linux checks for Sources/gor/Player/EngineObservation.swift.
//  Build and run (Linux, Swift 6, no AppKit needed):
//    swiftc -o g4-observation-tests/run \
//      Sources/gor/Player/EngineObservation.swift g4-observation-tests/main.swift \
//      && ./g4-observation-tests/run
//  (paths relative to the gor source root; compile the REAL shipped file,
//  never a copy). Exit 0 with "12/12 PASS" on success, 1 on first failure.
//
//  Red/green note: the surface is additive, so there is no old file to fail
//  against; compiling this harness without EngineObservation.swift is the
//  red state by construction. The behavioral pins below (nil mapping, type
//  coercion, center ordering) fail loudly on any regression of the shipped
//  implementation.
//

import Foundation

var failures = 0
func check(_ cond: Bool, _ label: String) {
    if cond {
        print("PASS \(label)")
    } else {
        print("FAIL \(label)")
        failures += 1
    }
}

func approx(_ a: Double?, _ b: Double) -> Bool {
    guard let a else { return false }
    return abs(a - b) < 1e-12
}

// A1: full mapping of every listed property into the typed snapshot.
do {
    let results: [String: Any] = [
        "time-pos": 123.5,
        "duration": 3661.0,
        "pause": true,
        "eof-reached": false,
        "idle-active": false,
        "metadata": ["title": "clip", "encoder": "x"],
        "media-title": "clip.mkv",
        "video-params/dw": 3840.0,
        "video-params/dh": 1600.0,
        "video-params/stereo-in": "sbs",
        "video-params/rotate": 90.0,
        "dwidth": 1920.0,
        "dheight": 800.0,
        "container-fps": 23.976,
        "estimated-vf-fps": 23.976024,
        "display-fps": 59.94,
        "frame-drop-count": 7,
        "decoder-frame-drop-count": 3,
        "hwdec-current": "videotoolbox",
    ]
    let s = EngineObservationTranslator.translate(results)
    let ok = approx(s.timePos, 123.5) && approx(s.duration, 3661.0)
        && s.paused == true && s.eofReached == false && s.idleActive == false
        && s.metadata == ["title": "clip", "encoder": "x"]
        && s.mediaTitle == "clip.mkv"
        && approx(s.videoParams.displayWidth, 3840.0)
        && approx(s.videoParams.displayHeight, 1600.0)
        && s.videoParams.stereoMode == "sbs"
        && approx(s.videoParams.rotationDegrees, 90.0)
        && approx(s.displayWidth, 1920.0) && approx(s.displayHeight, 800.0)
        && approx(s.containerFPS, 23.976) && approx(s.estimatedVideoFPS, 23.976024)
        && approx(s.displayFPS, 59.94)
        && s.frameDropCount == 7 && s.decoderFrameDropCount == 3
        && s.hwdecCurrent == "videotoolbox"
    check(ok, "A1 full property mapping")
}

// A2: missing keys map to nil, never to fabricated defaults.
do {
    let s = EngineObservationTranslator.translate([:])
    let ok = s.timePos == nil && s.duration == nil && s.paused == nil
        && s.eofReached == nil && s.idleActive == nil && s.metadata == nil
        && s.mediaTitle == nil && s.videoParams.displayWidth == nil
        && s.videoParams.displayHeight == nil && s.videoParams.stereoMode == nil
        && s.videoParams.rotationDegrees == nil
        && s.displayWidth == nil && s.displayHeight == nil
        && s.containerFPS == nil && s.estimatedVideoFPS == nil
        && s.displayFPS == nil && s.frameDropCount == nil
        && s.decoderFrameDropCount == nil && s.hwdecCurrent == nil
    check(ok, "A2 empty store -> all nil")
}

// A3: NSNull entries map to nil (mpv "unavailable" deliveries).
do {
    let s = EngineObservationTranslator.translate([
        "time-pos": NSNull(), "pause": NSNull(), "metadata": NSNull(),
        "frame-drop-count": NSNull(), "hwdec-current": NSNull(),
    ])
    let ok = s.timePos == nil && s.paused == nil && s.metadata == nil
        && s.frameDropCount == nil && s.hwdecCurrent == nil
    check(ok, "A3 NSNull -> nil")
}

// A4: mistyped entries map to nil, no crash, no coercion of garbage.
do {
    let s = EngineObservationTranslator.translate([
        "time-pos": "not-a-number",
        "duration": ["x": 1],
        "frame-drop-count": "seven",
        "pause": "yes",
    ])
    let ok = s.timePos == nil && s.duration == nil
        && s.frameDropCount == nil && s.paused == nil
    check(ok, "A4 mistyped -> nil")
}

// A5: nonfinite values pass through as delivered (documented store semantics).
do {
    let s = EngineObservationTranslator.translate([
        "time-pos": Double.nan, "duration": Double.infinity,
    ])
    let ok = (s.timePos?.isNaN ?? false) && (s.duration?.isInfinite ?? false)
    check(ok, "A5 NaN/inf pass through")
}

// A6: mapping is total and collision-free (neutral key <-> mpv name).
do {
    let names = EngineProperty.allCases.map { $0.mpvName }
    let neutrals = EngineProperty.allCases.map { $0.neutralName }
    let ok = Set(names).count == names.count
        && Set(neutrals).count == neutrals.count
        && names.count == 19
    check(ok, "A6 mapping total + unique (19 properties)")
}

// A7: the exact G4 surface from arch-195b is present with the exact mpv names.
do {
    let expected: [EngineProperty: String] = [
        .timePos: "time-pos",
        .duration: "duration",
        .paused: "pause",
        .eofReached: "eof-reached",
        .idleActive: "idle-active",
        .metadata: "metadata",
        .mediaTitle: "media-title",
        .videoDisplayWidth: "video-params/dw",
        .videoDisplayHeight: "video-params/dh",
        .videoStereoMode: "video-params/stereo-in",
        .videoRotation: "video-params/rotate",
        .displayWidth: "dwidth",
        .displayHeight: "dheight",
        .containerFPS: "container-fps",
        .estimatedVideoFPS: "estimated-vf-fps",
        .displayFPS: "display-fps",
        .frameDropCount: "frame-drop-count",
        .decoderFrameDropCount: "decoder-frame-drop-count",
        .hwdecCurrent: "hwdec-current",
    ]
    var ok = true
    for (prop, name) in expected {
        if prop.mpvName != name { ok = false }
    }
    check(ok && expected.count == 19, "A7 arch-195b surface pins exact mpv names")
}

// A8: center ingests in order, latest() wins, observers fire in order.
do {
    let center = EngineObservationCenter()
    var seen: [EngineObservedState] = []
    center.addObserver { seen.append($0) }
    var s1 = EngineObservedState(); s1.timePos = 1.0
    var s2 = EngineObservedState(); s2.timePos = 2.0
    center.ingest(s1)
    center.ingest(s2)
    let ok = center.latest()?.timePos == 2.0
        && seen.count == 2
        && seen[0].timePos == 1.0 && seen[1].timePos == 2.0
        && center.ingestedCount == 2
    check(ok, "A8 center order + latest + count")
}

// A9: metadata keeps string entries and drops non-string values; a clean
// string dictionary round-trips whole.
do {
    let clean = EngineObservationTranslator.translate(["metadata": ["a": "b"]])
    let mixed = EngineObservationTranslator.translate([
        "metadata": ["keep": "yes", "drop": 3, "alsodrop": NSNull()],
    ])
    let ok = clean.metadata == ["a": "b"]
        && mixed.metadata == ["keep": "yes"]
    check(ok, "A9 metadata string filtering")
}

// A10: removeObserver stops delivery; remaining observers keep firing.
do {
    let center = EngineObservationCenter()
    var first = 0
    var second = 0
    let token = center.addObserver { _ in first += 1 }
    center.addObserver { _ in second += 1 }
    center.ingest(EngineObservedState())
    center.removeObserver(token)
    center.ingest(EngineObservedState())
    check(first == 1 && second == 2, "A10 observer removal")
}

// A11: the three fps fields stay distinct (container vs estimated-vf vs display).
do {
    let s = EngineObservationTranslator.translate([
        "container-fps": 23.976, "estimated-vf-fps": 59.94006, "display-fps": 60.0,
    ])
    let ok = approx(s.containerFPS, 23.976)
        && approx(s.estimatedVideoFPS, 59.94006)
        && approx(s.displayFPS, 60.0)
    check(ok, "A11 fps fields distinct")
}

// A12: drop counts coerce from NSNumber and integral Double, reject fractional.
do {
    let a = EngineObservationTranslator.translate([
        "frame-drop-count": NSNumber(value: 7),
        "decoder-frame-drop-count": 3.0,
    ])
    let b = EngineObservationTranslator.translate(["frame-drop-count": 2.5])
    let ok = a.frameDropCount == 7 && a.decoderFrameDropCount == 3
        && b.frameDropCount == nil
    check(ok, "A12 drop-count coercion rules")
}

if failures == 0 {
    print("g4-observation-tests: 12/12 PASS")
    exit(0)
} else {
    print("g4-observation-tests: \(failures) FAIL")
    exit(1)
}
