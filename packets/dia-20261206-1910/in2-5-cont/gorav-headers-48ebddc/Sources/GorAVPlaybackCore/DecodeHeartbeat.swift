// DecodeHeartbeat.swift - gorav block 168 L14 kit binding: the player's
// OWN decode-progress heartbeat for the L13 soak --heartbeat-file /
// --require-heartbeat gate and the L11 thermal PROGRESS_FILE binding.
//
// CONTRACT (L13 r4): $GORAV_HB_FILE names a per-run file; the value must
// be the player/decoder's OWN DECODE COUNTER - decoded frames produced by
// THIS player run. Never a wall tick, never a CPU proxy, never a liveness
// beacon: the gate treats a non-advancing value as SOAK_INCONCLUSIVE
// (liveness is not decode progress) and a stall as HANG.
//
// PLACEMENT: the writer lives in GorAVPlaybackCore (pure Foundation,
// Linux-venue testable); the decode-event ping lives in ShellFrameSource
// (MacShell), at the point the player's OWN decoder emits a decoded frame.
// Disabled unless the environment names a file: default runs are
// byte-identical to before (no file, no syscalls, no behavior change).
//
// FAILURE DISCIPLINE: a heartbeat write failure NEVER throws into
// playback. It is counted (writeFailures) and the counter keeps
// advancing in memory; the gate's honest outcome for a missing/stale
// file is INCONCLUSIVE, which is the correct signal - telemetry must
// not break playback, and playback must not fabricate telemetry.
import Foundation

