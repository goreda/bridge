# cand-1ns-001: killed, and the reason is recorded so it is not proposed again

**Verdict: no consumer.** The line is `ASSParser`'s key-prefix guard at :269, and the feed's own consumer count for it is 0: nothing in the 149-file closure calls it. A typed refusal here would be a refusal nobody reads - rule 50, a row with no caller is a file, not a fix.

Measured 2026-12-19 05:55 +03 by the desk, against `snapshot:gorav-4b651d8d-modules@4b651d8d` (Sources/GorAVSubtitles/ASSParser.swift). The feed's own `consumer_call_sites` for this line is 0.

A killed candidate is not a backlog row. If the file gains a caller for this line, the candidate is re-mined from the new tree; until then it stays here with this reason attached.
