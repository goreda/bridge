# cand-in2-237: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `PhotonExportReadbackCore.swift:469` has 0 call sites; the surrounding export path already refuses `.provenanceUnrecorded` at :317, which is the typed refusal this candidate would add a second time.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVCore/PhotonExportReadbackCore.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
