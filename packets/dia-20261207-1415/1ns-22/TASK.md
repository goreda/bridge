# 1ns-22 review of the vendor-refresh file list (WL-14). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: snapshots/LATEST/archive/gor and snapshots/LATEST/gorav.
Files here, whole: none (inputs are existing bridge paths named below).
Item: STATUS: BLOCKED on the architect ruling for WL-14 (re-baseline vs additions-only). Do not start, and do not do the list-less part. The desk reopens this row when FILELIST.txt exists.
Block dia-20261207-1545 row 12 and section E: the vendor refresh (WL-14, brings gorav tracks 1-3) is one script with a file list. If the list is on the bridge at packets/dia-20261207-1415/1ns-22/FILELIST.txt, review it. If it is not there yet, say so in one line at the top and do the part that does not need it: list the vendor paths in the two snapshots, which are on one side only, which files differ in size, and which look like generated or binary files that must not be in a public bridge. Report each finding with the path searched.
Done = a table of path, in list or not, snapshot status, finding; a list of files to add and files to drop.
Command: no code run; report as returns/1ns-22/VENDOR-REVIEW.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-22/
