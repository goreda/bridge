# 1ns-17 review of returns/1ns-12 against the in2-15 formatter. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. returns/1ns-12/M1A-PATCH.diff prints three lines. Compare each with the text the plan wants: '[gorav] open', '[gorav] decode vt zero-copy=<yes/no> reason', '[gorav] present p95=<ms> over 10 s'. List every difference in text (separators, units, key=value, placeholder for a nil reason, basename in the open line) and say whether the open line leaks anything beyond the file name. Say what the present line does outside GORAV_D8_PROBES builds.
Done = a table of line, wanted text, patch text, difference, and a list of owner decisions.
Command: no code run; report as returns/1ns-17/M1A-REVIEW.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-17/
