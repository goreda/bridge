# 1ns-140 second reader: in2-103 (Swift 6 tests) and in2-104 (comment fix)
EXECUTED: hash checks, patch/cmp forward and reverse, prefix-strip cmps, PASS counts, output diffs and cmps, build-log reads, header text vs code line reads. NOT_RUN: Swift, builds, tests.

## (a) Hashes
in2-103: 0 non-OK. in2-104: 0 non-OK.

## (b) in2-103
orig/ files cmp == snapshots/LATEST/gorav subtitle-tests copies (both). ctl.diff and plan.diff: forward on the gorav originals cmp == edited/, reverse cmp == originals. Each edited file with the `nonisolated(unsafe) ` prefix stripped cmp == its original. One added line each: ctl line 12 `var failures`, plan line 18 `static var failures` (hunk offsets verified against the files). CONFIRMED.
PASS counts: ctl_M0_5 and ctl_M0_6_ed both 22 lines starting PASS; plan_M0_5 and plan_M0_6_ed both 44. CONFIRMED (22 and 44).
The six extra checks vs the archive versions: diff of in2-95 ctl_M0_5.txt against in2-103 ctl_M0_5.txt shows exactly three added lines (B-AUTOLOAD-FILE: excludes directories and dangling links; retains symlink candidate identity; refuses FIFO and symlink-to-FIFO); the plan diff shows exactly three (SP-TRAP: non-finite/unrepresentable hash distinctly no trap; distinct huge magnitudes keep distinct identities; -0.0 and +0.0 keep the same millisecond identity). Nothing else differs. CONFIRMED.
M0 == M1 == M2: cmp for ctl and plan in both modes (5 and 6_ed), all equal; Swift 5 and Swift 6 edited M0 outputs also equal. CONFIRMED.
Build logs: s6 unedited ctl fails at :15:14 "main actor-isolated var 'failures' can not be mutated from a nonisolated context" (the mutation site; declaration at :12) and plan at :18:16 "static property 'failures' is not concurrency-safe", matching the report's table. All six s6_ed logs and all six s5 logs contain no error line. The one-line edit sufficing for ctl (in2-95 needed two on the archive copy) is consistent with the tree difference found in in2-101/1ns-138.

## (c) in2-104
VTTParser.before.swift cmp == in2-94 stack2 VTTParser.swift. COMMENT-FIX.diff: forward cmp == VTTParser.after.swift, reverse cmp == stack2. Both files 413 lines (3 lines replaced by 3, no line-number movement, as claimed). Differing lines: 3 removed + 3 added, all starting "///"; non-comment differing lines: 0. With all "///" lines removed the two files cmp equal. CONFIRMED comment-only.
New header text vs code: "Cue settings skip unknown names (in2-89 H2)" matches stack2 :328 (`guard [...].contains(key) else { continue }`); "REGION settings refuse unknown names too" matches :406 (`default: throw VTTError.badRegion(line: ln)`); "bad values, duplicates and unknown region ids refuse" matches :333/:341/etc. (badSetting), :329 (duplicateSetting), :363 (unknownRegion). The text states current behaviour and takes no position on in2-97, as claimed. CONFIRMED.
The "also seen, not patched" item is real: stack2 lines 13-14 say STYLE/REGION are blocks only with the keyword "ALONE on the line", but after in2-89 H1 the code at :172 and :177 accepts a keyword followed by spaces or tabs. That sentence is stale too; the report flags it without patching, which matches the card's scope.

## (d) What the reports do not say
1. in2-103's table cites the ctl error at "line 15" and the edit at "line 12"; both are right (mutation site vs declaration), but a reader could miss that they are different lines of one mechanism. The build log shows the error column :15:14.
2. in2-104's "swiftc -parse ok" is the issuer's EXECUTED; not re-run here (Swift NOT_RUN on this box). It is consistent with a comment-only change.
3. The in2-104 DESK-NOTE records sha values for in2-102/103/104 from the lab page; not part of the card, no check run.
4. Nothing contradicts either issuer.

Swift NOT_RUN throughout; verification by patch, cmp, sed-strip, diff and log reads. Second reader: 1ns-140. Max 80 lines.
