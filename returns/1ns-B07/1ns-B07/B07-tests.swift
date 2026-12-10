// 1ns-B07 (PROP-sub-scale) test block, to append to the cue/track target's
// main-tip test file (not bridge-readable; same REQUEST file prerequisite
// as 1ns-223). Chained on 1ns-223's SubtitleCue.swift. check(_:_:) assumed.

// Q1: a reported value carries with source .property.
check(SubtitleCue.readSubScale(raw: 1.5, launchFallback: 1) == .value(SubtitleCue.SubScale(factor: 1.5), source: .property), "Q1 reported value, source property")
// Q2: an unset property falls back to the launch value, source reported.
check(SubtitleCue.readSubScale(raw: nil, launchFallback: 1) == .value(SubtitleCue.SubScale(factor: 1), source: .launchFallback), "Q2 unset falls back to launch default 1, source named")
// Q2b: a restored launch preference carries as the fallback value.
check(SubtitleCue.readSubScale(raw: nil, launchFallback: 1.25) == .value(SubtitleCue.SubScale(factor: 1.25), source: .launchFallback), "Q2b restored preference carries as fallback")
// Q3: a present but non-finite report is .nonFinite and does NOT fall back.
check(SubtitleCue.readSubScale(raw: .nan, launchFallback: 1) == .nonFinite, "Q3 NaN report refuses, no silent fallback")
// Q4: a non-finite fallback is refused, never coerced.
check(SubtitleCue.readSubScale(raw: nil, launchFallback: .infinity) == .nonFinite, "Q4 non-finite fallback refused")
// Q5: zero is a real reported value, not an unset stand-in.
check(SubtitleCue.readSubScale(raw: 0, launchFallback: 1) == .value(SubtitleCue.SubScale(factor: 0), source: .property), "Q5 zero carries with source property")
