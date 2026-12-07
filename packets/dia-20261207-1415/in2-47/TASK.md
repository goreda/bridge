# in2-47 face hold parameter table over the 90-frame fixture (A1, WL-34). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-34 (FaceHoldMachine r2), returns/in2-43/product, returns/in2-33. New test-support file FaceHoldSweep.swift (test only): run the machine over the 90-frame fixture for each pair of priority (the values the machine already offers) and goodFramesToLeave 2, 3, 4, 5, and print one row per pair: frames held, longest hold, number of hold starts, first frame of each hold. Goreda and the owner pick; do not choose or rank.
Done = one table with every pair, each row reproducible from the command, and a test that the shipped defaults row equals the in2-34 log.
Command: swiftc on the product files plus your test file, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-47/
