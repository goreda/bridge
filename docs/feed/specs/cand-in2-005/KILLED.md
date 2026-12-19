# cand-in2-005: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `GorAVLogLines.swift:35` has 0 call sites and the line is a `?? ""` on an optional path, with `basename` already covered by the module's own `openLine(path:)` tests.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVCore/GorAVLogLines.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
