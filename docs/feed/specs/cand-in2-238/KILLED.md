# cand-in2-238: killed, and the reason is recorded so it is not proposed again

**Verdict: measured-good.** `DemuxerPolicy.swift:45` is already the loud path: the line returns `.reject(reason: "\(kind) scheme not admitted: \(AdmissionTable.remoteScheme(of: url) ?? "(none)")")`, which names the kind, the scheme and the absence. There is nothing folded here to unfold.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVNativeProbeKit/DemuxerPolicy.swift). The feed's own `consumer_call_sites` for this line is 19.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
