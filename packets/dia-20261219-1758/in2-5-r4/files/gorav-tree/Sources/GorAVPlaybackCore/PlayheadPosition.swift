// Sources/GorAVPlaybackCore/PlayheadPosition.swift  (step 2; replaces step 1b file)
// G6: pure time-pos arithmetic and tracker. No clock reads, no I/O. Linux only / Mac NOT_RUN.


/// Pure position: anchor + elapsed play time, clamped. nil if anything is non-finite
/// or there is no anchor. Never publishes a non-finite value, never invents zero.
