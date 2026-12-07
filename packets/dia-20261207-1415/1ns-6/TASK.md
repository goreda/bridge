# 1ns-6 M1a: where the three log lines go (read-only placement). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddcd16cfbf1d21389e8a34016bae3fdd8557.
Files here, whole: none (inputs are existing bridge paths named below).
Item: M1a (gorav PLAN.md v6-3) wants three log lines on the existing open path with no behaviour change: '[gorav] open', '[gorav] decode vt zero-copy=<yes/no> reason', '[gorav] present p95=<ms> over 10 s'. From snapshots/LATEST/gorav/Sources (GorAVPlaybackCore, GorAVEmbeddedShell, GorAVMetalPresenter, GorAVMacShell) find the exact existing function and line where each value is already known. Quote the line, the variable that holds the value, and the nearest existing logger call. No code change.
Done = three entries, each with file:line, the variable and the logger already in that file (or 'none: needs a logger' with the nearest file that has one).
Command: no code run; report as returns/1ns-6/M1A-PLACEMENT.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-6/
