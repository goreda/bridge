# cand-1ns-008

Gap: Sources/GorAVSubtitles/SubtitleCueOutput.swift:96

absence is indistinguishable from failure: guard session == self.session, clock.isFinite else { return nil }

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 85240ba85c7cba7c763c0bd7b19fc2446fe4f60661971c041ff748e995133460.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SubtitleCueOutput.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
