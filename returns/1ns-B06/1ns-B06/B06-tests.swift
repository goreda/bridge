// 1ns-B06 (PROP-sub-pos) test block, to append to the cue/track target's
// main-tip test file (not bridge-readable; same REQUEST file prerequisite
// as 1ns-223). Chained on 1ns-223's SubtitleCue.swift. check(_:_:) assumed.

// P1: an unset property is a NAMED case, not a zero.
check(SubtitleCue.readSubPos(raw: nil) == .unset, "P1 unset is named, not zero")
// P2: zero is a real position (top of screen), distinct from unset.
check(SubtitleCue.readSubPos(raw: 0) == .set(SubtitleCue.SubPosition(percentOfScreenHeight: 0)), "P2 zero carries as a position")
// P3: the original position 100 carries.
check(SubtitleCue.readSubPos(raw: 100) == .set(SubtitleCue.SubPosition(percentOfScreenHeight: 100)), "P3 100 carries")
// P4: non-finite is reported, never coerced to unset or zero.
check(SubtitleCue.readSubPos(raw: .nan) == .nonFinite, "P4 NaN is .nonFinite")
check(SubtitleCue.readSubPos(raw: .infinity) == .nonFinite, "P4b infinity is .nonFinite")
// P5: declared-range edge 150 carries; the read path does not re-clamp.
check(SubtitleCue.readSubPos(raw: 150) == .set(SubtitleCue.SubPosition(percentOfScreenHeight: 150)), "P5 150 carries")
// P6: out-of-range carries (enforcement is the caller's property guard).
check(SubtitleCue.readSubPos(raw: -5) == .set(SubtitleCue.SubPosition(percentOfScreenHeight: -5)), "P6 out-of-range carries, not reinterpreted")
