# 1ns-125 second reader: in2-91 (sweep edge cases, issueCount)
EXECUTED: hash checks, all patch forward/reverse cmp, full line-by-line read of after/SubtitleSchedule.swift (153 lines), hand counts, log checks. NOT_RUN: Swift, tests, timings.

## (a) Verification
sha256sum -c: 0 non-OK. before/SubtitleSchedule.swift cmp == returns/in2-83/after/SubtitleSchedule.swift (116 lines). h1, h2 each apply alone forward (cmp == hunks/SubtitleSchedule.h{1,2}.swift) and reverse (cmp == before/). FIXES.diff forward cmp == after/, reverse cmp == before/. h1 then h2 in sequence cmp == after/ (h2 lands with offset 3, no fuzz).

## (b) H1: limit + 1 is the only add, and the guard
before/:75 is `let truncated = reaches(n, limit + 1)`; after/:78 is `let truncated = limit < Int.max && reaches(n, limit + 1)`. Grep over both files: `limit +` occurs only on that line. Every other use of limit is a comparison (out.count == limit, reaches(mid, limit), limit == 0) or the clamp max(0, issueLimit) at :28. Swift && short-circuits, so at limit == Int.max the `+ 1` is never evaluated: no overflow, truncated = false, m = n, full list built (pairs stopAt: Int.max). At Int.max - 1 the guard passes and limit + 1 == Int.max evaluates safely; behavior is a normal cap. Before the fix the trap is in argument evaluation, so it fires even for an empty cue list: the probe log shows Illegal instruction exit 132 for imax and imax-empty, and imax-1 gives issues=1 truncated=false. Matches the report. Negative limits: clamp to 0 at :28, then limit == 0 early-return at :81 with issues=[], truncated = (any issue exists); log: -1, -1000, Int.min all give issues=0 truncated=true on two overlapping cues.

## (c) H2: the Fenwick tree, line by line (after/:113-139)
Predicate counted: pairs with start_i < end_j && end_i > start_j, the same as the init's pair predicate (:60-62 tests lo/hi by file index with the same two strict inequalities; the predicate is symmetric, so the formulations coincide). Read:
- :114-116 ooo pass: identical expression to the init's ooo rule (:31-38), same max(maxStart, start) semantics, so the two agree by construction including NaN handling.
- :117 valid: NaN start or end excluded, matching the init's order filter (:44). NaN pairs can never satisfy a strict Double comparison, so exclusion loses nothing.
- :120-123 coordinate compression: ends of valid cues sorted, deduped in place (w compaction, removeLast trims), so vals is the distinct sorted end values and 1-based rank = position in vals.
- :124 countLE(x): binary search, number of distinct ends <= x; :125 rank(x) = countLE(x), correct because x is one of vals (lands just past the last equal value).
- :126-128 Fenwick: tree size vals.count + 1, valid indices 1...vals.count; add uses i += i & -i bounded by vals.count; prefix(r) sums ranks 1...r; prefix(0) returns 0 (loop skipped). No index can leave 1...vals.count.
- :129-130 byStart / byEnd ascending. Ties: insertion is strict (start_i < end_j), and the complement uses end_i <= start_j via prefix(countLE(start_j)), so the counted term is exactly end_i > start_j: both inequalities strict, matching the predicate. Equal-end ties inside the tree are handled by countLE taking the upper edge.
- :131-136 sweep: for each j in end order, insert all cues with start_i < end_j at rank(end_i), then ordered += inserted - prefix(countLE(start_j)) = number of i with start_i < end_j and end_i > start_j. A cue inserts itself iff start_j < end_j, and selfPairs counts exactly those. Zero-length and inverted cues never self-insert; inverted cues can still pair on both directions (checked: (1,10) vs (5,2) counts at both steps).
- :137 return ooo + (ordered - selfPairs) / 2: each distinct overlapping pair is counted once per direction (2), each self-pair once; the subtraction is even, so integer division is exact.

Hand list 1: (0,1),(1,2),(3,4)... use (0,1),(1,2),(2,3). Old loop: no pair satisfies both strict inequalities -> 0. Fenwick: per-j counts 1,1,1 -> ordered=3, selfPairs=3 -> (3-3)/2 = 0. Match.
Hand list 2: (0,10),(1,2),(3,4). Old loop: (0,10)x(1,2) and (0,10)x(3,4) -> 2; (1,2)x(3,4) fails 3<2. Fenwick: vals=[2,4,10]; j=(1,2): insert (0,10),(1,2), count 2 - prefix(0)=2; j=(3,4): insert (3,4), count 3 - prefix(1)=2; j=(0,10): none left, count 3 - 0=3; ordered=7, selfPairs=3 -> (7-3)/2 = 2. Match.

## (d) issueCount vs issues.count
Not truncated: issueCount == issues.count, checked two ways in the logs: diff91 runs issueLimit Int.max over all 13003 lists with 0 differences from the old full list, and its extras line says issueCount vs old.count differences = 0 of 13003. Truncated: issues is exactly the first limit entries (issues.count == limit, issuesTruncated = true) while issueCount is still the full count, so issueCount > issues.count and issueCount is the length the untruncated list would have. issueCount does not read issueLimit (confirmed in code: the property touches only cues).

## (e) What the report does not say
1. Exactness of the division: (ordered - selfPairs) is even because every distinct pair is counted in both directions; the report asserts the formula but not the parity argument. Verified by hand above.
2. The ooo pass in issueCount is textually the same expression as the init's, so the two cannot drift on NaN max() semantics; that is a stronger consistency argument than "0 differences on 13003 lists" alone.
3. count91 logs: all-overlap and nested at 100k both give 4,999,950,000 = n(n-1)/2, Int.max chain 100k lists 199,997 issues truncated=false, allovl 3000 = 4,498,500; s5 columns match s6 within timer noise. probes91-hunks confirms independence (h1 alone: no issueCount; h2 alone: imax still traps).
4. Nothing contradicts the issuer. Timings are single runs (issuer's own caveat), not rerun here.

Swift NOT_RUN throughout; verification by patch+cmp, code read, hand counts and log diff. Second reader: 1ns-125. Max 90 lines.
