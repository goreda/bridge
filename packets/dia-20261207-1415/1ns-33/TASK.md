# 1ns-33 inventory of what the bridge tree holds, by top-level directory. Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only. For every top-level directory of the bridge clone give: tracked file count, total bytes, and one category (lab return, packet, snapshot, native build output, evidence, other). Mark which directories are build outputs (native/build*) and how many files in them are binary. Do not list file contents. This is an inventory for goreda to decide pruning; do not propose deletions and do not delete anything.
Done = one table and a total line that equals git ls-files | wc -l.
Command: git ls-files, du and file(1) on the clone; report as returns/1ns-33/TREE-INVENTORY.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-33/
