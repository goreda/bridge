// AudioPacing.swift - GP-47 / M1 (164h) audio-master pacing policy and
// PlaybackClock adapter. Linux-testable: no AppKit/CoreAudio imports.
//
// Architect ruling 2026-10-30 19:51 (current main de9a3304): the clock
// authority behind nowSeconds() is audio-backed once audio runs
// (device-consumed frames / sampleRate), with a WALL fallback before the
// first anchor and for audio-absent sources. The composition (J3) injects
// this clock where the wall clock goes today - zero PlaybackCore edits.
//
// Epoch discipline (the ruling's unit/anchor-continuity condition):
// nowSeconds() ALWAYS reads on the owner's shared wall epoch. The audio
// correlation (GorAVAudioClock anchor) maps device-consumed samples onto
// that epoch: value(host) = mediaTime(host) + epochOffset. The offset is
// re-based at every anchor event so the value is CONTINUOUS across the
// wall->audio switch, across pause/resume, and across seek generation
// resets. nowSeconds() is monotonic as long as the device clock is.
//
// 2.2 no clock substitution: once a master has been anchored, losing it
// (fence on stop) surfaces as masterLost + a NaN reading - a fail-stop
// the session owner must terminate on, NEVER a silent wall fallback.
// NOTE on unguarded current-main AVSyncDecider: a NaN decision-now
// decides .show. The session MUST select the audio master only while
// hasMaster and tear down on masterLost; consuming that signal is J3's
// composition scope.
//
// Pause/quiesce (typed; 19:50 condition (a) counter hygiene): pause
// freezes the value (the sink holds its ring residual, so the
// device-consumed counter is frozen); intentional-pause silence is
// counted separately by the sink, never as underrun/overrun. Resume is a
// NEW clock generation (8.5 timeline change) whose anchor re-bases the
// epoch offset at the frozen value: no clock jump on resume, and no
// clock-drift decisions are made during the quiesced interval.
//
// Seek (M4 ring reset) is a new generation; the value stays continuous
// and monotonic across it (the pump re-anchors pts on arrival).
//
// G-A11: tolerances are caller-fixed inputs; no tuned constants here.
//
// Threading (architect 2026-10-30 20:09 cross-lane race verdict): the C
// core has no internal locking, and the pump thread READS this policy
// (nowSeconds -> value/hasMaster) while the session owner WRITES it
// (start/pause/resume/seek/stop/periodicAnchor). This type therefore
// SERIALIZES INTERNALLY: one NSLock guards every Swift field AND every
// C-core handle access made through the policy. nowSeconds() stays
// synchronous (brief lock, no allocation, no RT use - the AudioUnit
// render thread never calls it; it reads the sink's atomic pause flag).
// Direct use of `clock` outside the policy requires the caller's own
// serialization with policy calls (tests do this single-threaded).

import Foundation
import GorAVAudioClock
import GorAVPlaybackCore

/// Typed pacing receipts (architect 19:50 condition (d)): every transition
/// and refusal is counted; counters reconcile 1:1 with policy calls.
