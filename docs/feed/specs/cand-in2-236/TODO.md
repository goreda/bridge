# cand-in2-236

Gap: Sources/GorAVCore/PhotonExportReadback.swift:158

absence is indistinguishable from failure: guard width > 0, height > 0 else { return nil } [in bufferLayout]

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 44c598f3ab125f82443e60d6a42e909a53ddbc49249226bee19be13aece6d1f1.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/PhotonExportReadback.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
