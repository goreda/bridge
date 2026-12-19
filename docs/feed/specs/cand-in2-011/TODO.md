# cand-in2-011

Gap: Sources/GorAVCore/StereoStreamMetadataTransport.swift:267

a missing value becomes a plausible default: fields[field]?.observations ?? []

Module: GorAVCore. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 a92f5cf7993a618db5afe90fd25ff003c77f286a985e786108fc78879f0ba810.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVCore/StereoStreamMetadataTransport.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVCore).

Then run `python3 docs/feed/feed.py cut`.
