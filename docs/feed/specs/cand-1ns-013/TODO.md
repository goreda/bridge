# cand-1ns-013

Gap: Sources/GorAVSubtitles/EmbeddedCuePacket.swift:40

an empty value stands in for a failure: guard !payload.isEmpty, let text = String(data: payload, encoding: .utf8) else { return [] } [in cues]

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 11a30b20bb43e425689b0182f340f77769679afe99d75bf889d1768c5abb7195.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/EmbeddedCuePacket.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
