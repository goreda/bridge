# 1ns-200 Triage of the caller-less in2 returns: one table, read-only

Issued by goreda 2026-12-10 09:53 +03, block dia-20261210-0100 B4. Base: goreda/gorav main 3bfae06 (tree read at 529a72b6). Owner: 1ns. Full run, no pilot hold.

Why this card exists: the architect's count is 17 caller-less in2 returns (19 returns on the delivery branch minus the two wired, in2-26 and in2-27). The bridge lists 9 candidates under QUEUE-IN2TINCT "queued after the open cards" (in2-30, in2-31, in2-41, in2-28, in2-38, in2-45, in2-22, in2-17, in2-21). The rest are tracked nowhere, and no call site is named for any of them, so no card can be cut for a caller-less return (B8).

Item: a read-only triage table over the 17 returns. For each return, one row with:
- the module and its path on the delivery branch;
- whether gorav main has a caller today: the call site file:line, or `none`;
- the daily-path status in D3, D6 and D9 terms (subtitle text, hls, audio-only): on the daily path, off it, or not applicable;
- the proposed decision, one of: (i) `call site` with the file the architect should name, (ii) `park` with a decision number and the reason, (iii) `dropped` when landed code already invalidates the return, with the commit that did it.

Done = one table, 17 rows, every row carrying all four fields, no code and no patch. Rows whose caller is in gor go under a separate heading, `gor lane`, so the architect can route them without reading the table twice.

Rules: read only. No code, no patch, no branch, no push to the gorav or delivery tree. Nothing from a private tree path in the return: name modules and file:line only. If a return cannot be located, the row says `not found on the delivery branch` and names what was searched.

Return: returns/1ns-200/ with the table as a single Markdown file. Label every row's caller claim EXECUTED (checked on a clone) or NOT_RUN with its prerequisite.
