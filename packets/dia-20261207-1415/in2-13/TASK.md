# in2-13 SeekLandingStateMachine r4: pure per-seek baseline and tag adapter (from 1ns-10). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddc.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read returns/1ns-10/TAG-SITES.md (rows 17, 19 and recommendations R1-R3) and returns/in2-1-r2 whole file plus your r3. New pure file SeekTagAdapter.swift: mints one UInt64 tag per seek (the shell's seekCounter), captures per-seek baselines for cumulative counters (Frame0Poll refusalCount style) and turns a late closure event into advance(_, taggedGeneration:) input; counters that went backwards or tags from an older seek are dropped with a reason. No shell types: plain structs.
Done = fixtures: tag minted once per seek, late event after a new seek dropped, baseline delta correct across two seeks, counter reset handled, teardown applies to every generation. EXECUTED log with per-check lines.
Command: swiftc SeekTagAdapter.swift SeekLandingStateMachine.swift main.swift && ./a.out
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-13/
