// AUTHORED NEW (2026-10-17, K6 shell): macOS clock + window/display/audio
// sinks for GorAVPlaybackCore. Derived from mpv 0.41.0 macOS implementation
// (study-only, GPLv2+): video/out/mac/window.swift + view.swift (NSWindow/
// NSView ownership), common.swift (CVDisplayLink/CADisplayLink pacing),
// audio/out/ao_audiounit.m (AudioUnit render-callback pull model).
// Linux-safe: the whole module is AppKit-gated; core stays Linux-testable.
//
// M1 DELTA (2026-10-30, GP-47 / 164h, architect ruling 19:51 on main
// de9a3304): ShellClock becomes the audio-master injection point. Once an
// AudioMasterPacingClock is attached AND holds a proven anchor,
// nowSeconds() is AUDIO-BACKED (the AudioUnit device-consumed position
// mapped onto THIS wall epoch); before the anchor, for audio-absent
// sources, or with no attachment it stays the plain wall clock. A master
// lost after selection fails STOP (NaN), never a silent substitution.
// This closes the LANE_INTERFACES L1 gap ("Audio-master sync:
// NOT_IMPLEMENTED today") at the clock object the composition already
// injects - zero PlaybackCore edits (decide() stays J3's).
