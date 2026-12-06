// W-gdb-019: seek-vector pack model (adversarial seek vector pack).
//
// Added by the W-gdb-019 patch. Pack schema: seek-vector-pack/1, generated
// by kits/seek-vectors/generate.py (byte-deterministic). The pack asserts
// ONLY the pinned vocabulary of gorav @ 2112af0d60df16c5473173b664903f76ce54173e:
//   SeekAudioOutcome  (8 cases)
//   AudioSeekResult   { refused(AudioSeekRefusal) | nativeReady(...) | closeRequired(...) }
//   AudioSeekRefusal  (7 cases)
// No media bytes: synthetic stream descriptions only.
//
// STATUS: authored for Swift 6.1.2 / Foundation. NOT BUILT, NOT RUN in the
// authoring environment (no Swift toolchain there). The integrator must run:
//   swift run seek-composition-tests --seek-vectors kits/seek-vectors/seek-vectors.json
// and the negative control:
//   swift run seek-composition-tests --seek-vectors kits/seek-vectors/seek-vectors.json --negative-control
// See README-SEEKVECTORS.md for the one-line wiring into the existing main.

import Foundation

