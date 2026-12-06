// AudioPacingTests - M1 (164h) audio-master pacing qualification on the
// CURRENT-main surface (de9a3304): real GorAVAudioClock (C core) through
// the GorAVAudioClockSwift binding, the AudioPacingPolicy epoch mapping,
// and the REAL GorAVPlaybackCore FramePump + AVSyncDecider driven by a
// synthetic sink's device-consumed counter. No guard-v2 / ReadyGate types
// (absent from main, out of M1). Linux comp-scope evidence, NOT Mac
// qualification: the AudioUnit render callback itself is Mac-gated.

import XCTest
import GorAVPlaybackCore
import GorAVAudioClockSwift

/// Synthetic sink: the ONLY media-position authority is its
/// device-consumed frame counter (8.2: submitted-but-unheard never
/// counts). The "host" reading here is a fake shared wall clock, locked
/// to the counter for determinism.
