# cand-in2-232

Gap: Sources/GorAVCore/DecoderInventory.swift:106

absence is indistinguishable from failure: guard !invalidatedSessions.contains(id.session) else { return nil } [in snapshot]

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 bbd525d739d34f8d9644ccc5f46046f9b18171614aa3d7041d9e60ae91350724.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/DecoderInventory.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
