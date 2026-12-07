# in2-43 in2-40 r2: one-target build with the newest files. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-40, returns/DESK-DECISIONS-20261207-1745.md and the rows in2-34, 37, 38, 39. Rebuild the one-module product set with the newest file per name (machine from in2-39/seek, step from in2-39/wire, fill from in2-38, FaceHoldMachine from in2-34), no test mains and no reference copies. Report the file list with sha256 and source row, the build result, and the collision list if any extra file is added.
Done = a file list that builds as one module, with the exact swiftc line and exit code.
Command: swiftc -parse-as-library -emit-module on the file list; print the output.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-43/
