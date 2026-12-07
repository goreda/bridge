# in2-26 hand input choice (D1): pure decision and log text. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Block dia-20261207-1545 D1. Vision returns 0 hands on the 640-wide copy while the owner log shows ~10 hand frames/s. Pure file HandInputChoice.swift: given the results of the copy buffer and the full-size buffer for a worker (counts of observations, sizes), decide which buffer the hand request uses next (full-size when n>0 on full and 0 on copy; a stated rule otherwise; a switch parameter default on), and format the two log lines: '[hand] input=<w>x<h> orient=<o> mirrored=<b>' (once per worker, you track the once-ness in state) and a line naming the buffer used. Non-finite or zero sizes are refused with a reason.
Done = fixtures for each decision branch, the once-per-worker log, refused sizes. EXECUTED log with per-check lines.
Command: swift test, print the case table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-26/
