# cand-1ns-016

Gap: Sources/GorAVSubtitles/SubtitleAutoLoad.swift:36

a thrown failure is discarded: guard let entries = try? FileManager.default.contentsOfDirectory(atPath: listDir) else { return [] } [in listDir]

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SubtitleAutoLoad.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
