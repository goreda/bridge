# in2-40 one-target build of all integrated in2 product files. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: gor delivery tip ffb1ee73 (goreda/instinct branch mac-source-sync-20261103, archive/gor/...).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: product files in returns/in2-* named in returns/DESK-DECISIONS-20261207-1745.md integration order. Put them in one swiftc invocation (no test mains, no reference copies) and report: does it build, which type names collide, which files have to be left out. Return the file list and the build output.
Done = a file list that builds as one module, or the exact collision list.
Command: swiftc -parse-as-library -emit-module on the file list; print the output.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-40/
