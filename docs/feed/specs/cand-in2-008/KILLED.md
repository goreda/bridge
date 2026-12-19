# cand-in2-008: killed, and the reason is recorded so it is not proposed again

**Verdict: measured-good.** `OpenURLRouter.swift:46` sits in a router whose every refusal is already typed and named - `.unparseable`, `.magnetMissingBtih`, `.magnetBadInfoHash`, `.schemeNotAdmitted`, `.emptyHost` - recorded as measured-good in `BACKLOG-1NS.md` round 363. The guard returns nil inside a function that maps to those cases.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVCore/OpenURLRouter.swift). The feed's own `consumer_call_sites` for this line is 9.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
