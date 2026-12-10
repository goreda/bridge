# The counting runner: one rule for 1ns-227, 1ns-228 and 1ns-229

The desk rejected three returns for the same defect on 2026-12-11 between 00:56 and 01:00: 221, 214 v3 and 215 v2. Each one's card run came back `rc=0` with a bare `ALL_CHECKS_PASS`, `PASS lines 0`, and no count, because the test helper logs a line only when a check fails. The product work in all three is untouched by this revision. Only the evidence layer changes.

## The rule, the same for all three cards

1. Every check increments a `passed` counter, and every failure increments `failures`. A check that is skipped is not counted. A loop that asserts three times counts three.
2. Success prints exactly one line: `ALL_CHECKS_PASS n=<count>`, where `<count>` is the number of checks that actually ran. Failure prints `FAILURES=n` and exits 1.
3. The runner refuses to exit 0 on zero checks: if `passed == 0` at the end, print `FAILURES=0-but-no-checks` and exit 1. A green with no count is not evidence, and a runner that can produce one is not acceptable.
4. Do not touch the product file. Do not touch the assertions: the same checks, the same messages, the same values, only counted. If you believe a check is wrong, say which and why before changing it, and it becomes a separate card.
5. Keep the file's `@main` shape and its existing helper names; add the counter, do not restructure the suite.

## What each card's two runs are

- **Card run:** the card's rewritten test file against the product file the card returned. Expect `ALL_CHECKS_PASS n=<count>` with a count matching the number of checks in the file, exit 0.
- **Base run:** the **card's rewritten test file** against the base product export. Expect a compile failure, and the exact symbol named in the red differs per card, so read the section below rather than predicting.

Never run the base test file against the base product: it compiles and passes, and a green there proves nothing. `packets/dia-20261211-0040/RUN-COMMAND.md` carries the general form of this rule (rule 2) and the invocation (step 0 `mkdir -p .build`, the module line, both runner shapes).

## Per card

- **1ns-227** (221's re-cut): product `0b8f15e9`, base `753c2779`. Base red: the card's test does not compile because `scaledBorderAndShadow` is absent from the base product.
- **1ns-228** (214 v3's re-cut): product `094c5019`, base `855f9574`. Base red, already observed on the 01:00 run: `cannot find 'SubtitleColour' in scope` at the card's test `:148`, `:149`, `:150`. 64 check-like calls in the file, none counted.
- **1ns-229** (215 v2's re-cut): product `82549e21`, base `094c5019`. Base red, already observed: not `SubtitleColour` (the base carries it) but the next member, `value of type 'ASSParser.Style' has no member 'borderColour'` at `:189` and `type 'ASSParser' has no member 'resolveBorderColour'` at `:194`. 75 check-like calls in the file, none counted. Predict the red as that, not as SubtitleColour.

## The one extra run 229 carries

Run 228's rewritten test file against **229's** product file (`82549e21`) as well, and paste it. 229's file is a superset of 228's, and integration applies them in order 213 → 214 → 215; that run is what shows the order does not break the earlier card's tests. If it fails, say so plainly: it is a chain fact the desk needs before integrating, not a defect in this card.

## Second batch, 2026-12-11 01:28: the seven that came back without a count

The same rule applies to seven more returns, cut as 1ns-230 to 1ns-236 in `packets/dia-20261211-0125/`. Four of the seven are fragments (bare `check(...)` at top level) and need a runner built around them; three are already runners and only need the counter.

| Card | Row | Expected count | Base red names |
| --- | --- | --- | --- |
| 1ns-230 | SUB-CODEPAGE (219 v2) | 67 call sites; derive the exact count | the codepage seam: base has no `decode`, no `codepage` |
| 1ns-231 | CUE-INTERVAL (223 v2) | 37 call sites; derive the exact count | `SubtitleCue` has no member `timingRefusal` |
| 1ns-232 | CONF-global-sub-spacing (B04 v2) | 4 | `letterSpacing` absent from the base typography file |
| 1ns-233 | CONF-global-sub-margin-x / -y (B05 v2) | 8 | `MarginRefusal` absent from the base |
| 1ns-234 | PROP-sub-pos (B06 v2) | 7 | `SubPosition` absent from the base cue file |
| 1ns-235 | PROP-sub-scale (B07 v2) | 6 | `SubScale` absent from the base cue file |
| 1ns-236 | PROP-sub-start / sub-end (B09 v2) | 5 | `CueTimeRead` absent from the base cue file |

219 is the gate on 1ns-226: Track carry does not start until 219's counted run is green, which is why it is first on this list.

**Corrected 2026-12-11 01:30.** The first B-series figures were one too high on all five because the desk counted the header comment's mention of `check(_:_:)` as a check. The count is the number of top-level `check(...)` statements and nothing else: 4, 8, 7, 6, 5.

**And the five are fragments, not runnable files.** No `import GorAVSubtitles`, no `@main`, no `check` helper, so they cannot compile in the card's own tree; ops tried B05 and got `cannot find 'check' in scope` and `cannot find 'SubtitleTypography' in scope`. All five cards now require a runnable returned file: import, `@main`, counting helper, the same assertions, the count printed, the exit codes above. A fragment that needs another tree to compile is not a card return.

## Reconciliation, 2026-12-11 01:34: the two counts agree, and here is the line-by-line proof

goreda reported a discrepancy: the desk's 4, 8, 7, 6, 5 against ops' measured 4, 7, 6, 5. Read off the files themselves, the desk's numbers are the count of top-level `check(...)` statements and ops' four numbers are the same count for four of the five files. They line up exactly when the four are B04, B06, B07 and B09:

| Card | File | Top-level `check(...)` lines | Ops' number |
| --- | --- | --- | --- |
| B04 | `B04-tests.swift` | 4 (lines 12, 13, 14, 16) | 4 |
| B05 | `B05-tests.swift` | 8 (lines 10, 13, 14, 16, 18, 19, 21, 23) | not measured, the file did not compile |
| B06 | `B06-tests.swift` | 7 (lines 6, 8, 10, 12, 13, 15, 17) | 7 |
| B07 | `B07-tests.swift` | 6 (lines 6, 8, 10, 12, 14, 16) | 6 |
| B09 | `B09-tests.swift` | 5 (lines 9, 10, 12, 13, 16) | 5 |

So there is no one-too-many anywhere: B05's 8 is the number ops never measured, because B05 was the file that failed to compile. The desk's earlier 5, 9, 8, 7, 6 was wrong by one on all five, and that correction stands; the corrected set is what each packet carries, with its line list printed in the card itself so anyone can reproduce it from the file without trusting either party.

If ops' four files were not B04, B06, B07 and B09, say which four they were: the table above is the ground truth and the mapping is the only open question.

## Reconciliation, 2026-12-11 01:38: five files, one real difference, and it is B05

goreda's full table, desk against ops: B04 4/4, B05 8/9, B06 8/7, B07 7/6, B09 6/5. The desk column there is a mix of the desk's first numbers and its corrected ones, so here is the whole thing read off the five files at 01:34, with the raw occurrence count beside the statement count for each:

| Card | `check(` occurrences in the file | of which are statements | of which are the header comment's `check(_:_:)` | The card's number |
| --- | --- | --- | --- | --- |
| B04 | 5 | 4 (lines 12, 13, 14, 16) | 1 (line 3) | **4** |
| B05 | 9 | 8 (lines 10, 13, 14, 16, 18, 19, 21, 23) | 1 (line 4) | **8** |
| B06 | 7 | 7 (lines 6, 8, 10, 12, 13, 15, 17) | 1 (line 3, counted separately) | **7** |
| B07 | 6 | 6 (lines 6, 8, 10, 12, 14, 16) | 1 (line 3, counted separately) | **6** |
| B09 | 5 | 5 (lines 9, 10, 12, 13, 16) | 1 (line 4, counted separately) | **5** |

So the corrected desk numbers are 4, 8, 7, 6, 5 and they equal the file's statement counts. Ops' 4, 7, 6 and 5 for B04, B06, B07 and B09 are those same statement counts.

**Correction, 2026-12-11 01:31 (round 167).** The paragraph that stood here explained ops' 9 on B05 as a raw `check(` occurrence count including the header comment, and called it a definition difference. That explanation was wrong and is recorded here rather than deleted, because a tidy theory is what stops a recount. Ops recounted the file line by line and its 9 was its own miscount. All five now agree at B04 4, B05 8, B06 7, B07 6, B09 5 under one method. **When two counts disagree, recount the file first.**

**The rule, stated once so it cannot drift again:** a card's number is the number of `check(...)` **statements that execute**. A mention of the helper inside a comment is never a check. If a statement sits in a loop, the count is how many times it runs, and the card must say so. The runner prints that number; if the printed number differs from the card's, the return names the line that was added or dropped.

**Card name beside every number, in every table.** Five numbers against five cards is the shape where a shift is invisible: goreda read the desk's corrected 4, 8, 7, 6, 5 one position off and reported a disagreement on B06, B07 and B09 that did not exist. Redundant-looking, keep it anyway.

B05's card expects **n=8**.

## When two cards touch the same file and the later one supersedes the earlier

A real case, not a caveat: 228 and 229 both rewrite `ASSParser.swift` and its test file, 229 is the superset, and main ends on 229's files. 228's test file no longer exists on main, so 228's n=42 reproduces only on the chain tree (228's product, then 229's product on top).

Decided 2026-12-11 01:31 (round 167):

1. **The earlier card's number is never renumbered to the later card's count.** 228 closes at n=42, chain-tree measured, not at 49 and not at "42 of 49".
2. **The row says which tree its receipt came from.** The slice column carries a sentence naming the chain, e.g. `receipt is chain-tree measured (228 product 094c5019 then 229 product 82549e21) and carried forward; 228's test file does not exist on main after 229`.
3. **An empty slice cell means "reproduces from main".** A number that reproduces only somewhere else must say so there, because a reader cannot tell an empty cell from a declaration of nothing to declare.
4. **Supersession is recorded when the later card closes, not discovered later.** Whoever closes the later card writes the supersession into the earlier card's slice column in the same round.
5. **Containment is proved by the files, never by arithmetic on the two totals.** The method used for 228 into 229: compare the two test files as normalized line multisets, normalizing only the control-flow label renames, then corroborate at runtime on the merged tree. Zero of 228's lines absent from 229, 24 lines present only in 229, 42 against 49 at runtime with a difference of exactly 7. If a diff shows a line missing, both test files stay on main under different names rather than the gap being accepted.
6. **A LEDGER cell that gorav main fills is authoritative.** The desk's generator never re-emits a value over it; a regenerated row carries the existing slice sentence forward verbatim. If the generator would blank it, the generator gets fixed, not the row.
