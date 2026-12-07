# 1ns-19 dry-run of the 1ns-8 ledger patch. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: snapshots/LATEST/gorav/docs/LEDGER.tsv.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Run on Linux. Apply returns/1ns-8/LEDGER-PATCH.tsv to a copy of snapshots/LATEST/gorav/docs/LEDGER.tsv (replace the old evidence cell by the proposed cell for each row id, tab-safe). Report: rows changed (expect 12), every column other than evidence unchanged, line count unchanged (680), every changed row printed as a one-line diff of the changed identifier only. Do not push or commit the changed ledger.
Done = the counts and the 12 one-line diffs; the patched copy is returned as returns/1ns-19/LEDGER.patched.tsv.
Command: python3 script (return it as returns/1ns-19/apply.py), print the diffs.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-19/
