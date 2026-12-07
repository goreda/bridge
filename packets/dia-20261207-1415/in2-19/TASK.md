# in2-19 GorAVLogLines r2: reason placeholder and basename helper (from 1ns-12). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Your in2-15 prints reason=none for a nil reason; returns/1ns-12/M1A-PATCH.diff prints '-'. Make the placeholder one parameter (default 'none', your choice stays the default; goreda picks). Add a pure basename helper (path string -> last component, trailing slash, empty string, only slashes) for the open line. No Foundation path APIs beyond what compiles on Linux Swift 6.0.3.
Done = fixtures for both placeholders and the basename cases; earlier 26 checks still pass; EXECUTED log.
Command: swiftc GorAVLogLines.swift main.swift && ./a.out
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-19/
