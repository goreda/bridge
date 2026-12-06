// GorAVAudioClockSwift - thin Swift binding over the GorAVAudioClock C core
// (GP-47 r2 candidate, pinned zip sha256 1cc4c76cf1868ff98e260275a14392dc1cc41481d6d36da14e1d8c1098ecf47d).
//
// The binding is a 1:1 semantic mirror of gorav_audio_clock.h: every status
// and decision value maps by its C raw value, every refusal is reported,
// nothing is substituted. The C core never reads a system clock; the owner
// supplies the shared origin host clock here, once, at init.
//
// Threading: the C core has no internal locking; serialize external access
// like any single-owner session object. This class intentionally does NOT
// conform to Sendable.

import GorAVAudioClock

