# cand-in2-007: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `NativeFrameOwnership.swift:13` is `RecordedPTS.init?`, and `grep 'RecordedPTS('` over the whole 154-file tree returns no construction site: the type has no producer and no consumer. Measured this session.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVCore/NativeFrameOwnership.swift). The feed's own `consumer_call_sites` for this line is 2.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
