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
