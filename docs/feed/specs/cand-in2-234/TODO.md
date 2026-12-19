# cand-in2-234

Gap: Sources/GorAVCore/LabSwrConverter.swift:205

a missing value becomes a plausible default: let r = backend.convert(out: out ?? [], cap: Int32(cap), inPlanes: inPlanes, n: Int32(n)) [in K0]

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 0f39f005e0a701781f55f042aaac31058e87df12f3d939a65c1ee39bde7f16b4.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/LabSwrConverter.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
