# gor vendored tree: archive/gor/Packages/gorav at instinct 052d96f6f

The cut base for anything the lab builds against gor. The vendored copy here is the tree
gor's own `./build.sh` compiles, not a copy of goreda/gorav main: the two have diverged.

Measured, from the git objects of instinct 052d96f6f (not from a working tree):

- Files: 596, `FILES.tsv` carries path, bytes and sha256 for every one.
- `Sources/GorAVSubtitles/SubtitleCueDelivery.swift`: 9265 B, 190 lines,
  sha256 `14490ed73f9b4af8a0b0035a74ab490c4046db239b5261477f007c59f783e6e5`.
  It carries the producer's named refusals (`CueSampleRefusal`, `CueSampleOutcome`,
  `CueSampleCounters`, `sampleOutcome`), landed as 1ns-300 (6b6fa8907) and 1ns-301 (dfa3bd989).
  `SubtitleSidecarSession.swift` and the `cue-sample-out-tests` / `cue-sample-counters-tests`
  targets use that API.

Why this snapshot exists: the newest vendored snapshot before it was
`snapshots/e789bae7be80d9510d8445b948d80d36aa661735`, whose SubtitleCueDelivery.swift is
4467 B / 89 lines / c0def67c - 101 lines behind this one. A cut taken from that tree
reproduces the same defect one level down.

The vendored tree is identical at instinct 7cb1bd8a2 (scratch/compile-preset4-v2); the
delivery ref moved past 052d96f6f without touching archive/gor.
