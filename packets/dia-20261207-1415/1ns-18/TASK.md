# 1ns-18 one status table for the 40 open 199eb cards. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: cards as published at instinct168af857; returns/1ns-3, 1ns-7, 1ns-11, 1ns-14.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. Merge returns/1ns-3, 1ns-7, 1ns-11 and 1ns-14 into one table for cards 01..40: card, state (open, applied, wrong target, stale, unknown), the retarget text if any, and what the owner must supply. Do not guess for cards 01..06 (pointed earlier; mark UNKNOWN if the returns do not cover them). Keep the count line.
Done = 40 rows, a counts line, and a short 'owner must supply' list with no duplicates.
Command: no code run; report as returns/1ns-18/CARDS-STATUS.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-18/
