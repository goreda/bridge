# cand-1ns-005: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `SubtitleAutoLoad.swift:34` has 0 call sites; the discovery path this guard sits in is already covered by cards 1ns-302/1ns-303 (`discoverOutcome`). A second refusal on the same path would be two vocabularies for one fault.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVSubtitles/SubtitleAutoLoad.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
