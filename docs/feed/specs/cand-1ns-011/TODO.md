# cand-1ns-011

Gap: Sources/GorAVSubtitles/SubtitleSidecarPlan.swift:35

absence is indistinguishable from failure: guard !path.isEmpty, !format.isEmpty else { return nil }

Module: GorAVSubtitles. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 8f387a6b0310e7fb9ddc821dcb6955fc5374ede59c06a65d17807e31709b7846.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVSubtitles/SubtitleSidecarPlan.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVSubtitles).

Then run `python3 docs/feed/feed.py cut`.
