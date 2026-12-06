// AUTHORED NEW (2026-10-17, K6): gorav playback core - Linux-testable.
// Pure Swift, no AppKit, no CFFmpeg. Derived from mpv 0.41.0 playloop/video
// timing (study-only, GPLv2+): mpv's video.c decides per frame between
// display, drop (late past vsync), or wait (early); audio is the sync
// master when present (mpv audio.c ao chain). gorav maps: this core owns
// the decisions and queues; the macOS shell owns NSWindow/CAMetalLayer
// display (mpv video/out/mac/*), CVDisplayLink pacing (common.swift), and
// AudioUnit output (ao_audiounit.m) as swappable sinks behind the
// protocols below, so everything decidable is testable off-Mac.
import Foundation
