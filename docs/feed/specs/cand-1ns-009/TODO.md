# cand-1ns-009

Gap: Sources/GorAVSubtitles/SubtitlePlan.swift:267

absence is indistinguishable from failure: guard case .policy(let p) = SubtitleOverridePolicy.parse(configuredValue: configuredValue) else { return nil }

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 3842a55857391b1ae9b9604052fc7d317e77e2dc597a81432843e825ed4fa0af.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SubtitlePlan.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
