# implement-a-foreign-locator-resolves-in-its-own-repository - a locator in another tree is resolvable there

Block dia-20261230-0955, cut by the croupier on 2026-12-30 at 09:55 +03; card
`implement-a-foreign-locator-resolves-in-its-own-repository`. Module: bridge. Size S2. integrator: desk
target file: `tools/check-public-locators.py` and `tools/check-dispatch-verdict.py`
target tree: bridge
toolchain: python3 (standard library) plus `git ls-remote` against the named repository; no product toolchain
result line: `FOREIGN_LOCATORS_OK qualified=<n> ok=<n> red=0 unreachable=0`
runnable: yes - both gates and the ledger are in this tree at tip `f7f0fe767`; the run reads one qualified locator out of a row and resolves it with `git ls-remote`, which is a network read of a public repository and changes nothing

**The one sentence this card exists for.** A landing that happened in `goreda/gorav` is a fact, and this ledger cannot
record it: the landing commit does not resolve in `goreda/bridge`, so `check-dispatch-verdict.py` reads the cell as
`LANDING_SHA_PUBLISHED` and `check-public-locators.py` reads the same token as a locator that resolves nowhere - and the
row is then left blank, which is the first defect the column was added to fix.

## Measured at the cut, at bridge tip f7f0fe767

The 194v2 row's landing is `goreda/gorav` `d63b5edc3fe50aa673011d144cc63a105bada226`, an ancestor of that repository's
main `cb77c9b5`, authored and committed by `croupier <croupier@bridge>` at 2026-12-29 23:26:59 +03. Written into
`landing_commit` as a bare sha, three gates refuse the row in the same run:

    LANDING_SHA_PUBLISHED implement-in2-194v2-surface-intent-consumer landing_commit carries 'd63b5edc3fe5'
    CELL_HEX implement-in2-194v2-surface-intent-consumer verdict_source carries 'landed at goreda/gorav d63b5edc3fe50aa673011d144cc'
    LANDING_WITNESS_UNRESOLVED implement-in2-194v2-surface-intent-consumer the witness cell does not resolve: it is not a citation
    PUBLIC_LOCATORS_RED (new=6)

None of those three is wrong about what it measured, and all three are wrong about the fact: the commit resolves, in the
repository the row names. `unresolved-hex(...)` is not the answer either - writing "unresolved" over a commit that resolves
elsewhere is a false statement made to pass a gate.

## What the card asks for

1. A landing cell may carry a qualified locator: `landing=<repo>@<sha>`, one token, no prose - `landing=goreda/gorav@d63b5edc...`.
2. The gates resolve the sha in the repository the token names (`git ls-remote`, or the API when the remote is not
   reachable from the running seat), and print one of three verdicts with their counts:
   - `FOREIGN_OK` - the sha exists in that repository and is an ancestor of its main; the row passes.
   - `FOREIGN_RED` - the sha does not exist there; the row is red.
   - `FOREIGN_UNREACHABLE` - the repository could not be read; neither red nor green, its own bucket with its own count,
     and the row is not counted as `landed` in that run.
   "I could not resolve it" is a bucket, not a verdict, and a run that could not reach a repository says so on its line
   rather than passing the row.
3. The qualified form is what `LANDING_SHA_PUBLISHED` and `CELL_HEX` accept for a landing in another tree; a bare sha in
   `landing_commit` keeps its current refusal, because a bare sha says nothing about where to look.

## Acceptance

`bash run.sh` in this packet prints `FOREIGN_LOCATORS_OK qualified=<n> ok=<n> red=0 unreachable=0` over every row whose
landing cell carries a qualified locator, and the three verdicts appear with their counts on the gates' own lines. The
194v2 row passes under `FOREIGN_OK` and no longer prints `LANDING_SHA_PUBLISHED`. A run that cannot reach the repository
prints `FOREIGN_UNREACHABLE` with its count and does not count the row as landed. The run at the cut prints the state
above, and that is the measurement this card was cut on.
