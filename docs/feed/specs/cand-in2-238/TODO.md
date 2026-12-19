# cand-in2-238

Gap: Sources/GorAVNativeProbeKit/DemuxerPolicy.swift:45

a missing value becomes a plausible default: return .reject(reason: "\(kind) scheme not admitted: \(AdmissionTable.remoteScheme(of: url) ?? "(none)")") [in url]

Module: GorAVNativeProbeKit. Base snapshot:gorav-4b651d8d-modules@4b651d8d, sha256 d90229e6fa304ebc56de48c3fe0f798a79d18650ad4f50b838160a490ece2efa.

Two edits and this is a card:

1. Edit `patched/Sources/GorAVNativeProbeKit/DemuxerPolicy.swift` in place. The cut refuses a file identical to the base.
2. Write `tests/ACCEPTANCE-tests.swift`: top-level code in one file, one
   PASS/FAIL line per check, `ALL_CHECKS_PASS n=<count>` at the end, and
   exit 1 with `NO_CHECKS_MEASURED` when nothing ran. The test imports the
   module by name (GorAVNativeProbeKit).

Then run `python3 docs/feed/feed.py cut`.
