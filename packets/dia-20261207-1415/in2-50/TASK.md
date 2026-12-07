# in2-50 layer_check r5 option on the gorav headers copy (shape check). Lab: in2.
Issued by goreda 2026-12-07 (block dia-20261207-1415, section E). Base: bridge main 8a7b3c7a (public clone).
Files here, whole: none (inputs are existing bridge paths named below).
Item: Inputs: returns/in2-44 (layer_check.py r5, ci/), packets/dia-20261206-1910/in2-5-cont/LAYER-MAP.md, gorav-headers-48ebddc/ (headers copy of the real Package.swift). Run r5 on that copy with --read-plugin-binary off and on, report exit code, SUMMARY line and every WARN or FAIL with its line for both. F4 (BridgeDemux, StereoLookNativeContract layer) is not yours to decide: report them as WARN as they are.
Done = two runs with logs, a diff of the two SUMMARY lines, and a sentence saying which plugin or binary targets the real file has (counts only).
Command: python3 ci/layer_check.py with the usual arguments; no code change.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/<row>/ plus the executed test log. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates onto the gor delivery branch. Linux Swift 6.0.3, Foundation only, one type family per file.
Return: returns/in2-50/
