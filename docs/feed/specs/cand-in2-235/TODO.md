# cand-in2-235

Gap: Sources/GorAVCore/OpenURLRouter.swift:125

a missing value becomes a plausible default: let pathOnly = URLComponents(string: url)?.path ?? "" [in ok]

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 1f42c5b5614ca1e099b695aa647fdbeac35ae73ef91903f68546a2ebf0ad0a32.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/OpenURLRouter.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
