# cand-in2-230: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `AdmissionTable.swift:60` has 0 call sites. It is the same file as cand-in2-001 (:58, 2 call sites), so if a card is cut here it is that one.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVCore/AdmissionTable.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
