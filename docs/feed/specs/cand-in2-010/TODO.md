# cand-in2-010

Gap: Sources/GorAVCore/PhotonExportReadbackCore.swift:466

a refusal is answered without a reason: guard !matches.isEmpty else { return false }

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 336bfb9992dfb0b3aa0b4f513853b09003810b08a56c0eeac37e163b5966df26.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/PhotonExportReadbackCore.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
