# 1ns-139 second reader: in2-102 (Mac checklist)
EXECUTED: hash check, file:line reads of the archive MetalPresenter.swift, the gorav copy, both GorAVEmbeddedSession.swift trees, SubtitleCue.swift, and the in2-93/in2-98 diffs; API checks against public AppKit knowledge. NOT_RUN: every checklist step (no Mac), Swift compiles of the snippets.

## (a) sha256sum -c
0 non-OK (CHECKLIST-in2-102.md only).

## (b) Snippet API checks (EXECUTED as source/doc reads; compilation itself NOT_RUN)
M1: NSTextField(wrappingLabelWithString:) exists and matches presenter usage (gorav copy :48); alignment, font systemFont(ofSize:weight:) (:53), isSelectable (:54), stringValue, cell! (NSControl.cell is NSCell?), cellSize(forBounds:) (archive :126), NSRect(x:y:width:height:), .greatestFiniteMagnitude, debugDescription: all real, no line identified as non-compiling. The width 1232 matches the archive presenter: safe = visible.insetBy(dx:24, dy:24) (:118), so 1280 - 48 = 1232.
M2: @testable import is needed and sufficient: displayCues is internal (archive :93), subtitleVideoRect internal (:69), subtitleLayoutRefused private(set) with internal getter (:71). MetalPresenterView(frame:) public (:67, :99). SubtitleCue(index:startSeconds:endSeconds:lines:) public with styleName defaulted (SubtitleCue.swift:17). Optional.map(cue) types correctly. One friction point, not a hard error: `v.subtitleVideoRect = { v.bounds }` - the property type is (() -> NSRect?)? (:69), so the NSRect return promotes implicitly and compiles, but the closure strongly captures v (retain cycle; harmless in a one-shot tool; the real code at :500 uses [weak self, weak v]). No line identified as definitely non-compiling; the checklist itself says "adjust names if the compiler objects".
M3: setSubtitlePosition(50) is the internal view method (archive :157), reachable under @testable; the shell path EmbeddedSession :448-450 -> MetalPresenter public @MainActor setSubtitlePosition :417 -> view :419. Chain verified.
M4: returns/in2-93/PRESENTER-PROPOSED.diff exists and is byte-identical to the in2-98 copy (cmp), and in2-98 verified it dry-runs on both presenter copies (1ns-136).
M5: no snippet. Citations checked: OpenIntentClassification.swift:53 (vtt -> .subtitle, exact), AutoLoad.swift:11 (extensions, exact), .failed("subtitleSidecar:\(refusal)") at GorAVEmbeddedSession.swift:469 - exact in the ARCHIVE copy (see e1).
M6: commands only.

## (c) Do the stated readings follow from the cited code
M1: yes. The guard at :127 (height must be finite and > 0, else nil) plus the pair logic at :153-154 (one nil fails both frames) means "" measuring 0 implies the pair refusal (H0); a positive height implies H1. The blank/newline strings map to C3/C6 as stated.
M2: yes. :116 refuses when subtitleVideoRect is nil, so the closure is required; row mapping to model98-out.txt C1, C2, C6, C7, C8 matches those rows (1ns-136 d).
M3: yes. :160-161 measures first while a label is shown and returns false on refusal; :450 turns false into unsupportedCommand.
M4: yes. The hunk hides lines-isEmpty cues in displayCues; cueFrames :124 skips hidden labels, so rows 1 and 3 can no longer refuse; [""] stays measured (1ns-136 f2).
M5: yes. With vtt absent from AutoLoad.swift:11, opening movie.mkv discovers nothing (no event); a dropped .vtt is classified .subtitle at OpenIntentClassification.swift:53 and then refused by the loader, surfacing as .failed("subtitleSidecar:...").
M6: yes as a gate.

## (d) Step order vs decisions
EXECUTED as a consistency read. M1-M4 settle D4 and inform D1 (cheapest first: M1 needs no package); M5 informs D6/D7/D5; M6 gates all wiring. Nothing is consumed before it is produced: M4 depends on M2/M3, M5's reading needs no earlier step, M6 last as the gate is consistent with in2-99's "not wired before this passes". The checklist order is about gathering information, so doing the presenter steps before the wiring decisions does not conflict with in2-99's integration order (presenter check at step 4 there). CONSISTENT.

## (e) What the checklist does not say
1. GorAVEmbeddedSession.swift:469 is the ARCHIVE line number. The two trees differ (cmp: archive vs gorav differ from line 130); the LATEST/gorav copy prints the same event at :334 (verified in 1ns-134). The checklist does not name the tree; a Mac run against the gorav tree would find the string at :334.
2. M2's closure creates a retain cycle (view -> closure -> view); compiles, leaks for the tool's lifetime. The real code avoids it (:500-511).
3. M2's helper names both cues index 1; harmless here (cueFrames never reads index) but a copied-paste trap.
4. M1's reading maps "   " (C3) to a possible refusal, but cueFrames :124 gives HIDDEN labels height 0 and skips them; a 0-height refusal can only come from a SHOWN label, so M1 must be read with displayCues :96 (a lines-isEmpty cue is still shown without the hunk). The checklist says this implicitly via C1.
5. in2-103 is cited in M6 for B-AUTOLOAD-FILE symlink/FIFO rows; those are in2-103's rows, verified in 1ns-140 (separate card).
6. Nothing contradicts the checklist.

Swift NOT_RUN throughout; all checks are source and doc reads. Second reader: 1ns-139. Max 80 lines.
