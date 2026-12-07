# 1ns-5 review of the layer-edge check (in2-5). Lab: 1ns.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: goreda/gorav main 48ebddcd16cfbf1d21389e8a34016bae3fdd8557.
Files here, whole: none (inputs are existing bridge paths named below).
Item: Read-only review of returns/in2-5 (layer_check.py, fixture, log), packets/dia-20261206-1910/in2-5-cont/LAYER-MAP.md and gorav-headers-48ebddcd16cfbf1d21389e8a34016bae3fdd8557/. Does the script read the layer map correctly (targets not in the map, test targets, executables)? Does the fixture contain an upward edge that fails and a clean tree that passes? List false positives and false negatives you can show from the files, and the smallest change that fixes each.
Done = each finding cites script line and map line; a final line says whether the script is fit to run in CI as a report-only step.
Command: no code run; report as returns/1ns-5/REVIEW.md.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/1ns-5/
