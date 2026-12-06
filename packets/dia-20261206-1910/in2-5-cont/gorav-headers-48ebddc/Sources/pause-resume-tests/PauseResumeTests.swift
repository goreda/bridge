// M1 pause/resume/close tests (Linux): proves the typed pause contract on
// the ACTUAL FramePump - freeze with held frame un-admitted, cancel-safe
// park, resume arrival reanchor without lurch, seek-while-paused stale fence,
// window-close observer typed end. Pure Swift fakes; no FFmpeg.
// Deterministic: a WaitGate traps the pump inside a pacing wait when the
// test needs a HELD frame (fake clock otherwise outruns real sleeps).
import GorAVPlaybackCore
import Foundation

