# in2-46 font wf end to end: WireDrawList items to WireStroker stamps on the 90-frame fixture (A1, WL-8). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-41 (WireDrawList), returns/in2-43/product (the newest file per name), returns/in2-33 (Wire90Frames). New pure test-support file WireDrawListRun.swift (test only, not product): for each of the 90 frames build the draw list and then the stamps from WireStroker for every stamp item, and print one row per frame: item count, triangle count, stamp count, first and last stamp vertices. Report any frame where a count differs from the frame's inputs. Do not change a product file.
Done = 90 rows print, counts reconcile with the inputs on every frame (or the mismatching frames are listed), one test fails if WireDrawList order changes.
Command: swiftc on the product files plus your test file, print the table.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-46/
