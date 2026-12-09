# REPORT in2-83 (fix card: quadratic SubtitleSchedule build, in2-76 F1 / in2-81 F1)
Bridge last read: 2026-12-09 01:36 UTC, tip 6be43592 (round 65). Nothing applied to any repo.
Base: before/SubtitleSchedule.swift, sha256 dd2afbc4... equal (cmp) to snapshots/LATEST/gorav/Sources/GorAVSubtitles/SubtitleSchedule.swift and to the stage-3 file.

## Change (FIXES.diff 111 lines, whole file in after/; one file)
- (a) The overlap search is a sweep over cues sorted by (start, file index). For a cue a, the inner scan walks later-sorted cues and BREAKS at the first one that starts at or after a's end. The exact old predicate is still evaluated on every candidate pair. Cues with a NaN start or end never satisfy the predicate and are left out of the sweep. The outOfOrder pass is the old loop, linear.
- Cap: `issueLimit` (new init parameter, default 10_000, `init(cues:)` still compiles) and a new `issuesTruncated: Bool`. When the full list is longer than the cap, `issues` is EXACTLY the first `issueLimit` entries of the old list (same content, same order) and issuesTruncated is true. The old list of a prefix of the cues is a prefix of the full list, so the code binary-searches the smallest cue prefix that holds `issueLimit` issues and only builds that part; cost is O(log n * (n + cap)).
- activeCue is untouched.

## EXECUTED (Linux, Swift 6.0.3, modes 6 and 5; outputs byte-identical across modes)
- (d) Forward and reverse patch with cmp: OK.
- (b) Differential tests83.swift vs a verbatim copy of the old loop: 13003 random lists (grid with equal times, zero length, inverted, NaN, +-inf, duplicate indices: 6000; ascending with touching/nested: 3000; reversed: 1500; nested: 1500; larger up to 400 cues: 1000; empty, single, duplicates: 3). 4554 lists contain a NaN, 12367 have at least one issue.
  - 107 lists have more than 10000 old issues; for them new == old.prefix(10000) with the flag true.
  - The 12896 lists at or below the cap: 0 differ from the old code in content or order.
  - Capped runs: 103388 runs with caps 0, 1, 2, 3, 7, count-1, count, count+1 against old.prefix(cap) and the flag: 0 differences (71313 of them truncated).
  - activeCue vs brute force: 41000 queries, 0 differences.
- (c) Timings (out/timings.txt; Swift 6 / Swift 5 within 10%):
  - Disjoint cues, old -> new: 20k 0.157 s -> 0.001 s; 40k 0.635 s -> 0.001 s; 100k 6.7 s (5.9 s Swift 5) -> 0.003 s.
  - Chain (each cue overlaps 2 before it), old -> new: 100k 6.5 s -> 0.004 s (old gives 199997 issues, new gives 10000, truncated).
  - All 8000 cues overlapping, under `ulimit -v` 1.8 GB: old 0.82 s, 31,996,000 issues; new 0.001 s, 10000 issues. 12000 all overlapping: old crashes (Illegal instruction in swift_slowAlloc, exit 132); new 0.001 s, 10000 issues.
  - 100k all overlapping, new: 0.005 s, 10000 issues, truncated true.
- (e) contentID and plan output: the 89 probes76 rows (contentID, plan, overlay, schedule issue rows S01-S05) are byte-identical before vs after in both modes. Nothing in the module reads `issues` (grep): SubtitlePlan and Controller only construct the schedule. Expected result confirmed: no contentID or plan change.

## What the cap changes
Callers that read `issues` for a list longer than 10000 now get the first 10000 and issuesTruncated true. Below that, nothing changes. The full count is not kept; if goreda wants it, add `issueCount` (one more counter in the sweep would cost the O(k) the cap removes), so I did not add it.

## Judgment calls
- Cap semantic = prefix of the old list (not an arbitrary 10000). Cap 10000 as proposed by the card; it is a parameter.
- New public API: `issueLimit:` parameter, `issuesTruncated`, `defaultIssueLimit`. Source-compatible. SubtitleSchedule is Equatable, so the flag takes part in ==; goreda decides whether that matters.
- before-build cannot compile the issuesTruncated rows, so the differential is built against after only; the old loop is embedded verbatim in the tests.

## NOT_RUN / limits
- Darwin build, other callers outside the module.
- Adversarial worst case (HYPOTHESIS, not measured): many inverted or zero-length cues inside one long cue can make the candidate scan long while few pairs satisfy the predicate; a probe was not run.
- Memory of the new code at 8000 all overlapping was not profiled beyond surviving the 1.8 GB limit.

Files: before/, after/, FIXES.diff, tests83.swift (whole), out/diff-after-swift{6,5}.txt, out/timings.txt, out/probes76-*, SHA256SUMS.
