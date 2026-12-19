# cand-in2-007

Gap: Sources/GorAVCore/NativeFrameOwnership.swift:13

absence is indistinguishable from failure: guard let t = ticks, timeBaseNum == 1, timeBaseDen > 0 else { return nil }

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 37bbdb7525341114cdab3e53969f8bb0c1055aae37b4987850a06629109bcdec.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/NativeFrameOwnership.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
