# cand-in2-001

Gap: Sources/GorAVCore/AdmissionTable.swift:58

absence is indistinguishable from failure: guard let r = url.range(of: "://") else { return nil }

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 8a07127b1f1c85cd6cef5404d74f1b793b521dca4c60931073146dd82495fc3b.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/AdmissionTable.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
