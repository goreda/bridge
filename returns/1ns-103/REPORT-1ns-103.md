# REPORT 1ns-103: second reader of in2-69 and in2-70. Read plus patch only. Base: bridge main e355780c. Card sha256 9d6b86d940e7d915 (matches). Swift NOT_RUN throughout.

## (a) EXECUTED. sha256sum -c: in2-69: every mirrored file OK; the one listed-but-not-mirrored file (schedule-differential-old-product.txt.gz, 11.8 MB, card says not mirrored) reports "FAILED open or read", expected; its gunzip sha256 e9b69de5... is in cmp-evidence.txt with the new-product side equal. in2-69-addendum 2/2 OK. in2-69-addendum2 5/5 OK. in2-70 28/28 OK.

## (b) EXECUTED (patch + cmp + sha256)
- in2-69/FIXES.diff on the pinned SRTParser.swift (49ab4d12, byte-identical at LATEST/gorav and a8153e1a) and SubtitleSchedule.swift (dd2afbc4, LATEST/gorav): applies clean, cmp BYTE-EQUAL to returns/in2-69/SRTParser.swift and SubtitleSchedule.swift.
- in2-70/ASSParser.diff reverse-applied (-R) on returns/in2-70/ASSParser.swift: clean, sha256 225e91dbdb8c57da145f552f2969ec459bd8371e762194014d41c61004fd0e10. The lab claim 225e91db... is CORRECT, and equals the combined in2-67+in2-68 file from my 1ns-99 (b).

## (c) R8 segment tree vs the loop (NOT_RUN, read on returns/in2-69/SubtitleSchedule.swift)
- NaN / infinite: init? returns nil when any start or end is not finite (:72) or the list is empty (:71); the caller then runs the old loop verbatim (:33-41, the loop text is unchanged at :38-39). Output equal BY CONSTRUCTION.
- Finite lists: the tree finds exactly the loop's set, in the loop's order. earlierOverlaps (:88-96): the binary search keeps starts < end_i (strict, :90-92); collect descends only nodes whose max end > start_i (strict, :100) and keeps leaves with j < i (:103); found.sort() (:95) yields ascending j, the loop's order (:38 iterates 0..<i ascending). The loop predicate start_j < end_i && start_i < end_j (:38-39) is the same two strict inequalities.
- Equal starts: the sort is by (start, index) with an explicit index tiebreak (:76), so ties are deterministic; a zero-length earlier cue at the same start has end_j == start_i and fails the strict end test in BOTH implementations. Same issues, same order.
- One caveat by reading: correctness rests on the tree's max-end pruning (:100); the recursion (:106-107) visits both children, so no prefix node is skipped. I verified the invariant by reading only; the lab's 2530-list differential (sha e9b69de5 both products) is their EXECUTED evidence.
- Fallback equality: yes — the fallback IS the old loop on the same array (:33, :38-39), so NaN/infinite lists are equal trivially; the lab's g9/g10 rows cover it (their logs).

## (d) R7 refusal (NOT_RUN, read on returns/in2-69/SRTParser.swift)
Catches (:58-59, inside the text loop so every text line including the first is checked): the S20 shape (digits-only line, next line a valid timing, blank separator missing); CRLF and CR-only files (normalized at :31-33 before the check); leading-zero numbers ("007" passes isPositiveInt :66); a timing line with a coordinate tail (parseTiming tolerates it); and the accepted false positive: real digits-only text followed by a line that merely STARTS like a timing (lab judgment call 3).
One shape it should catch but does NOT: a digits-only line followed by an INVALID timing line (bad timestamp, dot milliseconds): try? parseTiming at :58 is nil, the guard stays silent, and the broken block is absorbed into the previous cue's text — the silent merge R7 exists to prevent, with a malformed header. (A whitespace-padded number line " 2" is likewise not caught, but that is never a valid header either, so it is consistent rather than a hole.)
in2-72 interaction (card read): none conflicting. in2-72 keeps reading and validating the file's own number (R7's isPositiveInt :48 and the new :58-59 stay the validators) but stops using it as identity, assigning a 1-based running counter at load. R7 decides which files parse; the counter only renumbers what parsed. Orthogonal and complementary by reading.

## (e) in2-70 duplicate Text (NOT_RUN, read on returns/in2-70/ASSParser.diff and the combined file)
- Case-insensitive: YES. The guard is eventFields.filter({ $0 == "text" }).count == 1 (diff +2 lines), and eventFields comes from splitFields, which trims and lowercases (combined ASSParser.swift:163), so "TEXT" and "text" count as one name. The README says the same.
- First Dialogue row: the check sits in the Dialogue branch right after the R2 guard, so it runs on every Dialogue row and throws at the FIRST one; a file whose Format repeats Text but that has no Dialogue row loads unchanged (R2's row-level design, in2-68 e4/e6 reasoning applies).

## (f) Addendum 2: what g1..g10 would need (test text only, no code)
The 10 FAILs compare the returned issues array verbatim against the full old-loop reference; 845bf184 caps issues at the first 64 witnesses and carries the exact count in issueTotal (1ns-100 (b)). The lab's own differential-vs-845bf184.txt shows: issues == full reference on 1523 lists, issues == first-64-of-reference on all 2530, issueTotal == reference count on all 2530, 0 failing. So the test text would change the comparison to: issues equals the FIRST 64 of the reference AND issueTotal equals the reference count. s1-s12 and g0 already pass because their lists stay at or under 64 issues.

Swift and macOS NOT_RUN; every behaviour claim above is a source read (prerequisite a Swift run; the labs' logs are their own EXECUTED claims).
