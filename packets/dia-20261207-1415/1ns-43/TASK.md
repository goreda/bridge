# 1ns-43 diff review of layer_check r5 against r4. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. diff -u returns/in2-36/layer_check.py returns/in2-44/layer_check.py, and the same for run_fixtures.py. List each hunk with what it touches. Show from the files that with the option off the exit codes and messages are the r4 ones (fixtures and lines), and which five checks are new. Say whether ci/layer-check.sh passes the option.
Done = hunk table, a defaults-unchanged check with line cites, the five new checks listed.
Command: diff and grep on the clone; report as returns/1ns-43/R5-DIFF.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-43/
