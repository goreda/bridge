# cand-1ns-004: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** `SRTParser.swift:81` has 0 call sites. The parse is reached through the parser's public entry, but the specific line has no caller and the card would have to invent one.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVSubtitles/SRTParser.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
