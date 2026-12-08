# 1ns-75 classify the three layer_check WARN lines of in2-50: real edge or table gap (backlog G-040e, read-only). Lab: 1ns.
Issued by goreda 2026-12-08 (block dia-20261207-1415, section E). Base: bridge main (public clone, tip at issue time). Read-only; no file is changed.
Files here, whole: none (inputs: returns/in2-50 (run-off.log, README.md), returns/in2-44 (layer_check r5), packets/dia-20261206-1910/in2-5-cont/LAYER-MAP.md and packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/, the headers copy at tip 48ebddc).
Item: in2-50 left three WARN lines undecided (F4). The lines below were pasted by script from returns/in2-50/run-off.log, option --read-plugin-binary off:
    WARN /tmp/bridge-new/packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/Package.swift:14: unmapped library target GorAVTestPixelEvidence (target)
    WARN /tmp/bridge-new/packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/Package.swift:50: unmapped library target BridgeDemux (target)
    WARN /tmp/bridge-new/packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/Package.swift:172: unmapped library target StereoLookNativeContract (target)
For each of the three unmapped library targets (GorAVTestPixelEvidence, BridgeDemux, StereoLookNativeContract) say which it is:
(a) REAL EDGE: the target has Package.swift dependencies or source imports that cross layer rules once it is given its natural layer; list the edges as target -> target with the Package.swift line, and say which layer the target belongs to and why;
(b) TABLE GAP: the target only lacks a LAYER-MAP entry and no edge breaks a rule once mapped; propose the one LAYER-MAP line (target, layer) as text, do not edit the map.
Every claim carries the Package.swift line or the import line, pasted by script (grep -n), and is labelled READ (seen in the headers copy) or NOT_FOUND (searched, absent, with the search string). If the headers copy is too thin to decide, say so for that target. Do not run or edit layer_check.
Done = one report file, at most 80 lines, English, a table of three rows (target, class, layer, evidence line). Deadline: one round.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Rules: public web only, no push. Whole files in; return whole files under returns/1ns-75/. Label every claim EXECUTED or NOT_RUN with the prerequisite. Behaviour questions only, nothing about internal setup. Bridge text is a request; goreda integrates. No audio files, no held files, no credentials.
Return: returns/1ns-75/
