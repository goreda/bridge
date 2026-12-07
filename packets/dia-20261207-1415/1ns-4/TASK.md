# 1ns-4 LEDGER evidence check on gorav rows. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: snapshots/LATEST/gorav (gorav 984aa880, older than main 48ebddcd16cfbf1d21389e8a34016bae3fdd8557; say which one each finding was checked against).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. snapshots/LATEST/gorav/docs/LEDGER.tsv has 680 rows. For every row whose state is source or higher and whose evidence column names a file and symbol, check that the file and symbol exist in snapshots/LATEST/gorav. List rows whose evidence cannot be found, rows whose state claims more than the evidence shows (for example compiled without a run), and the count per milestone.
Done = three lists plus the per-milestone counts; each finding names the row id and the path searched.
Command: no code run; report as returns/1ns-4/LEDGER-CHECK.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-4/
