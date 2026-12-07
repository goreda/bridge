# in2-48 one-module build of 20 product files: in2-43 set plus WireDrawList and WireDefaults. Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-43/product (18 files), returns/in2-41/WireDrawList.swift, returns/in2-45/WireDefaults.swift. Build all 20 files as one module, -parse-as-library -emit-module and -c -wmo, and list every name collision. Also run in2-45's main.swift against the 20 files and report whether the 24-row table is unchanged. Return FILE-LIST.md for the 20 files (name, sha256, source row) and the build logs. No file edits.
Done = both builds exit 0 (or the exact errors are returned), FILE-LIST.md hashes match the source rows, the table diff against in2-45 test.log is stated.
Command: swiftc as in in2-43 README, then diff.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-48/
