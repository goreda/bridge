# cand-1ns-017

Gap: Sources/GorAVSubtitles/SubtitleController.swift:138

absence is indistinguishable from failure: guard secondaryVisible, let s = secondarySchedule else { return nil } [in s]

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 4b9a7486b8507856b292a50c19ed3f855394df9f1f866c1d71cb8eea6290d7b2.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SubtitleController.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
