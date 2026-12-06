// W-gdb-019: seek-vector replay harness + negative control.
//
// Replays the pack against a candidate seek planner and scores each vector's
// decision table. The built-in PinnedSeekCompositionModel encodes the
// orchestration semantics visible in the pinned SeekComposition.swift
// excerpt (lines 232-285, packet pin 3eb39d30...) plus the packet's pinned
// ABI decisions:
//
//   1. videoSeek() false (refused PRE-mutation): resume with ring intact ->
//      videoRefusedResumed; if resumeProducer also refuses -> closeAudio ->
//      resumeRefusedMuted.
//   2. Committed seek, not parked, firstFrameAnchor() nil (RULES.md:69 gate
//      timeout) -> closeAudio -> firstFrameTimeoutMuted.
//   3. parkedVideo == true: the gate is vacuous while the render path is
//      quiesced; anchor = nil, producer rearmed with nil shared anchor.
//   4. After a COMMITTED video seek there is NO rollback: refused ring
//      reset / refused audio seek / frame0 timeout CLOSE the audio leg
//      (typed mute):
//        ring reset refused       -> ringResetRefusedMuted
//        audio seek typed refusal -> refusedMuted
//        av_seek_frame error (can mutate even on failure) -> closeRequired,
//          never resume
//   5. Success -> nativeReady.
//
// PACK SCHEMA CONVENTION (not excerpt-derived): acceptedTargetTicks =
// clamp(target, 0, duration) + editListOffsetTicks; see pack 'conventions'.
//
// SV-011 RESOLVED by the integrator (arch-196s, 2026-11-15): parked + ring
// reset refused -> ringResetRefusedMuted. Confirmed against
// Sources/GorAVSeekComposition/SeekComposition.swift: parkedVideo skips the
// frame0 anchor gate only; resetRingForSeek still runs and its refusal goes
// to closeAudio + ringResetRefusedMuted. The pack author's truncated-excerpt
// assumption (ringResetRefusedResumed) was wrong.
//
// STATUS: NOT BUILT, NOT RUN (no Swift toolchain in the authoring
// environment). Integration: one line in the existing
// seek-composition-tests main, see README-SEEKVECTORS.md.

import Foundation

/// A candidate seek planner scores one vector into a decision table.
/// Wire the real SeekComposition orchestration in behind this protocol to
/// replay the pack against product code.
