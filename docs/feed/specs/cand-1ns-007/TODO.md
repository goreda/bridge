# cand-1ns-007

Gap: Sources/GorAVSubtitles/SubtitleCueDelivery.swift:30

absence is indistinguishable from failure: guard !closed, session == self.session, generation == self.generation, filmTime.isFinite else { return nil }

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 8f8d3906f5affce5fbdff864be0ad8f6b54fc8de58e5d72363645b5687e2e779.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SubtitleCueDelivery.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
