# 1ns-142 second reader: in2-105 comment hunks. Lab: 1ns.
Bridge main 20d9bbb7 (round 75). Public files only. No patch to any product file. EXECUTED on this box (Linux). Swift NOT_RUN here (patch+cmp, grep and log reads only).

## (a) sha256sum -c on returns/in2-105
EXECUTED: 37 of 37 OK, zero failures.

## (b) H1, H2, H1+H2 forward and reverse on the 104 after file
EXECUTED: base = after/VTTParser.104.swift, patch -f -p1 (diff paths are a/VTTParser.swift, so the file sits at the scratch root).
H1 fwd cmp equal; H1 rev cmp equal; H2 fwd cmp equal; H2 rev cmp equal; H1+H2 fwd cmp equal; H1+H2 rev cmp equal (each against the named after file or back to the 104 file).
Chain EXECUTED: stack2 VTTParser + 104-COMMENT-FIX.diff + H1+H2.diff == after/VTTParser.104+H1+H2.swift (cmp equal).
Comment-only spot check EXECUTED: dropping /// lines, 104+H1, 104+H2 and 104+H1+H2 each equal the 104 file exactly.

## (c) Each new comment vs the code line it describes
EXECUTED, read on after/VTTParser.104.swift (code identical to stack2):
- H1 ("keyword alone, or followed only by space/tab; STYLE foo is a cue identifier"): matches :172-173 hasPrefix("STYLE") plus dropFirst(5).allSatisfy(space or tab) and :177-178 the same for REGION; "STYLE foo" fails the allSatisfy and falls through to the identifier path. Probe rows P1-P6 (logs/probe.VTTParser.txt) corroborate: P3/P6 load "STYLE foo"/"REGION foo" as identifiers.
- H2 ("zero or more text lines; none gives lines == []"): matches :196 textLines = Array(block[(k + 1)...]) with no emptiness guard anywhere below; missingText is declared (:43) but never thrown in this file. Probe rows P7/P8 load cues with lines == 0.
Both comments state what the code does; no claim found wrong.

## (d) Dead-case grep for missingText, tree-wide
EXECUTED on the bridge clone at 20d9bbb7:
- Stack 2 (returns/in2-94/stack2, == in2-105/orig): VTTParser.swift has missingText only at :43 (declaration). Dead in the stack, as in2-105 says.
- Tree-wide, one older copy still throws it: packets/198z/fix-starters/W-gdb-198z-1nstinct-03-fix/exact-source/Sources/GorAVSubtitles/VTTParser.swift:197 (pre-in2-92 fix-starter snapshot, not the stack).
- SRTParser.swift:73 and ASSParser.swift:239 throw their own ParseError.missingText, a different enum, live in the stack and in the w-0263/0265/0266 packet copies. Not part of the dead case.

## (e) What the report does not say
1. Its grep ("only the declaration") is stack-scoped; tree-wide the 198z fix-starter copy still throws VTTError.missingText (d above). Historical snapshot, so the claim stands for the stack, but the scope is unstated.
2. Probe ran stack2 vs the final file only; the intermediates (104-only, 104+H1, 104+H2) are covered by swiftc -parse, not by the probe. NOT_RUN by in2-105, fine for comment-only changes.
3. H1, H2 and H1+H2 also apply cleanly onto orig stack2 directly (their context lines are untouched by the 104 fix; verified here). Not required by the card, noted for completeness.
4. SubtitleCue.swift:3-5 and REGION lines:0 are flagged without hunks; the report says so itself, so no hidden gap.
5. The report gives no sample count for the grep over the other 12 files' comments (VTT, empty, lines, refuse, limit, Int.max, overflow); result only.

## Result
All in2-105 claims I could check verify. No defect found. NOT_RUN: Swift compile, Darwin, any product tree.
