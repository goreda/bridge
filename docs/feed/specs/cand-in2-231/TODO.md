# cand-in2-231

Gap: Sources/GorAVCore/Boundary.swift:48

an empty value stands in for a failure: public var current: UInt64 { guard let c = cell else { return 0 }; return gorav_aload(c) } [in c]

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 6a206697b39630237aad96d11526a320bfd144049183371be3ce340f9038e980.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/Boundary.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
