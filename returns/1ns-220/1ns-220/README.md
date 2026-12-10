# 1ns-220 PLAN-CONTENTID-ORDER (2026-12-10)

Files:
- SubtitlePlan.swift (whole changed file; packet base 43597997, gorav main 5cb5d9a)
- base-SubtitlePlan.swift (byte-identical packet export)
- SubtitlePlanTests.swift (whole test file for subtitle-plan-tests; PROVENANCE
  FLAG: the packet ships only SubtitlePlan.swift, so the test file is the
  public-snapshot copy; rebase the P-block if main tip's is newer)

Change (inside compute only): canonicalise by sorting on the named key before
anything reaches the hash. The rule, in the doc comment: cues by (rounded
start milliseconds, then index); styles by name, then serialized bytes
(fontName, exact fontSize bitPattern, colour) on a name collision; override
reports by (cueIndex, tags); skipped styles by (line, reason). Extra
tie-breaks only make each order total (Swift's sort is not stable); fully
equal elements hash identically anyway. The returned plan keeps the caller's
order; rendering order unchanged. Sorting, not a commutative hash, so
duplicates stay visible (P7 pins this). No feed, no rounding, no existing
identity rule changed.

Tests P1..P7 added (no existing case touched): cue permutation keeps the ID;
style permutation keeps the ID; different content differs; one changed cue
time differs even under permutation; the canonical fixture's pinned contentID
is unchanged (0x558b8731f098e59e); duplicate cue indices still report
PlanFinding; two identical cues differ from one.

EXECUTED here: construction; independent re-derivation with a second
(Python) implementation of the exact feed: canonical fixture old order ==
sorted == permuted-input == 0x558b8731f098e59e; today's unsorted permuted
input differs (the bug); changed content and duplicate-vs-single differ.
NOT_RUN: swift run subtitle-plan-tests (no toolchain); prerequisite: Linux
Swift 6.0.3; goreda or in2 runs it. The P5 pin carries the re-derived value;
the run confirms it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitlePlan.swift SubtitlePlanTests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.
