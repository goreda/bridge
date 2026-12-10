# 1ns-220 PLAN-CONTENTID-ORDER (PROP cut, 2026-12-10)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under block dia-20261210-1405.


Target tree: goreda/gorav (the module file below is a gorav file, so the card is checkable against the public gorav trees). The gor-side call site, if any, is out of this card and is not verifiable from the bridge.
Source: `Sources/GorAVSubtitles/SubtitlePlan.swift` at gorav main tip 5cb5d9a. Base export: `files/base-SubtitlePlan.swift`, sha256 in BASE-SHA256.txt.

## Why this card exists

`SubtitlePlanContentID.compute` (line 134) feeds cues, styles, override reports and skipped styles in array order. Two plans with the same content in a different order therefore get different contentIDs, and the presenter is invalidated for a change that never happened. Nothing in the file sorts.

## What to build

1. Canonicalise by sorting on a named key before anything reaches the hash: cues by (rounded start milliseconds, then index); styles by name, then by their serialized bytes when names collide; override reports and skipped styles by their own stable key. The key is written in the doc comment.
2. The ordering must be inside `compute` only; the returned plan keeps the caller's order, so rendering order is unchanged.
3. Do not make the hash order-insensitive instead. A multiset or XOR-fold hash hides duplicates, so two plans with two identical cues and one with a single cue would take the same identity. Sorting is the fix; a commutative hash is not.
4. State the ordering rule in the doc comment, so a future caller does not re-sort and silently change the identity.

## Done means

- P1..P6 in `subtitle-plan-tests`: a permutation of cues yields the same contentID; a permutation of styles yields the same contentID; different content still yields a different contentID (these are the two tests the desk reads first); changing one cue time changes it; changing one style field changes it; the pinned contentID for the existing canonical fixture is unchanged from today's value; a plan with duplicate cue indices still reports its `PlanFinding`.
- Run: `swift run subtitle-plan-tests`. Paste the command, the PASS/FAIL counts and the exit code.

LIGHT: no macOS run on the lab side. Linux Swift 6.0.3 only. A row that cannot run on Linux is written NOT_RUN with the reason, never as passed.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav which goreda integrates on the gorav lane.

Secret scan: run `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` and paste the command with its exit code. No credentials, no user data, no licensed fonts, no private source, no private tree paths in any file of the return.

Return the whole changed file, the whole test file, the base export you started from, and a README that names the run command and its output. Nothing else.
