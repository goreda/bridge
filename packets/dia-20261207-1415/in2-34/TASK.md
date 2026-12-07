# in2-34 FaceHoldMachine r2: priority order and leave count as parameters. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-24. The machine fixes priority fail>hand>conf (a proposal) and leaves after 3 good frames. Make both parameters of a Config (default = today's values), keep the 35 checks passing unchanged, and add fixtures for priority hand>fail and leave count 1 and 5.
Done = the 35 earlier PASS lines unchanged, new fixtures pass, default Config output equals the in2-24 output over a 90-frame run.
Command: swiftc on the files you return, print the case table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-34/
