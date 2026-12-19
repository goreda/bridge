# cand-in2-233

Gap: Sources/GorAVCore/GorAVLogLines.swift:64

absence is indistinguishable from failure: guard let ms = window.p95Milliseconds(now: now) else { return nil } [in presentLine]

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 e9aa9fa1f605a6ae4eff0a9fef94659b09c4bd76225d55ef6e329c6f1d6837a8.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/GorAVLogLines.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
