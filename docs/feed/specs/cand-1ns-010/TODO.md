# cand-1ns-010

Gap: Sources/GorAVSubtitles/SubtitleSchedule.swift:75

an empty value stands in for a failure: guard !cue.startSeconds.isNaN, !cue.endSeconds.isNaN else { return 0 }

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 845bf18470daea7e7c71e5ab9e08cce9f83cff023971c35a4f6343ddfeb08995.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SubtitleSchedule.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
