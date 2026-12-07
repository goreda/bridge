# in2-15 M1a log line formatters (pure, from 1ns-6). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: M1a wants three lines: '[gorav] open', '[gorav] decode vt zero-copy=<yes/no> reason', '[gorav] present p95=<ms> over 10 s'. Read returns/1ns-6/M1A-PLACEMENT.md. New pure file GorAVLogLines.swift: three formatters plus a rolling 10 s p95 window over (timestamp, duration) samples with a stated percentile rule (nearest-rank, say so), empty window prints no line, non-finite samples dropped, reason tokens from the placement file passed through unchanged. No logger, no AppKit, no gorav types.
Done = fixtures with hand-computed p95 for 1, 10, 100 samples, window expiry at exactly 10 s (state which side), yes/no and nil reason cases; printed table.
Command: swift test, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-15/
