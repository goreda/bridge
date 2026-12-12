card=1a  base=da61ed77  lines=78  sites=1  files=1  tree=72f37f48  revision=hiza  gates=linux_full

# Card 1a hiza: the summary line says "green, N instrument errors"

1a landed before the card text arrived, and the landed form already matched the card on everything but the
summary's wording: it printed `; instrument-errors N` where acceptance 3 asks the run to read
`green, N instrument errors`. One line, plus the verdict that names it.

```
AVSyncGoldenChecker.swift  hunks=1 added=3 removed=1  patched_sha256 8d06c2776f632388...  lines=80
```

Base is the landed file: `da61ed77...`, 78 lines. `ClockScenarioReplay.swift` is untouched by this delta and
keeps its landed `c31078f2...` / 71 lines.

## What already matched, so it is not in the diff

- `bitsDouble` returns `Double?`, the four fields emit `INSTRUMENT-ERROR <case> tick <i> field=... input=...`,
  and no verdict is taken from an unreadable field.
- The counter and the exit code: `(pass, fail, instrument)`, `exit(3)` when any instrument error occurred.
- Both files typecheck at 0 errors.

## What this delta changes

The summary now leads with the verdict and the instrument count, so a reader cannot mistake "green" for "green
with defects":

```
clean  : avsync-golden-tests: green, 0 instrument errors; base 1 PASS 0 FAIL; +1ms flips 1; -1ms flips 1   (exit 0)
broken : avsync-golden-tests: green, 3 instrument errors; base 1 PASS 0 FAIL; +1ms flips 1; -1ms flips 1   (exit 3)
```

Measured in this box on the desk's own fixtures: with one unparsable `waitBits` the base form produced three
product FAIL rows carrying `want=wait(nan)`; the patched form produces three INSTRUMENT-ERROR rows and no such
FAIL.

## The clock half of 1a is dead, and it is reverted here

`files/ClockScenarioReplay.revert.patch` puts the landed `c31078f2...` / 71 lines back to its base
`d264b537...` / 56 lines (`4ed363da...`), hunks=2 added=8 removed=23, and the result of applying it is
byte-identical to the base.

Measured, not argued:

- `grep -rn 'replayClockScenarios' Sources/` returns **two lines, both the definition** (`seek-pacing-tests` and
  `timing-ledger-tests` copies). There is no call site anywhere in the tree.
- `timing-ledger-tests` compiles only `TimingLedgerTests.swift` and `SPSCTests.swift` (`Package.swift:203-204`),
  so the copy in that directory is not built at all.
- `seek-pacing-tests` does build its copy, and `SeekPacingTests.swift` does not call it. Neither target has a
  `main.swift`.

So a patch on that file changes no behaviour in either direction, and it should not sit in the lane. My earlier
sentence - that its summary line lives in an entry point outside the card's file list - was wrong: there is no
entry point to hold it. That was an assumption stated as a measurement, and this is the correction.

`AVSyncGoldenChecker.swift` is the half that is wired (`avsync-golden-tests` is an executable target with its
entry point in the file) and it keeps the hiza.
