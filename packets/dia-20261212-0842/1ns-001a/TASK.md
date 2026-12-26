card=1  base=4b651d8d  sites=1  files=2  tree=4b651d8d  revision=r4a  gates=linux

# Card 1 a (site 3): an unreadable field is an instrument error, not a NaN verdict

Only site 3 of card 1. Sites 1-2 (`RealSeekTests.swift`) and site 4 (`e1-headless-tests/main.swift`) are separate
deltas: site 1-2's target needs the FFmpeg adapter and its fixture, and site 4's base blob in the desk's copy is
`e979afc1` / 854 lines against the card's `0cc206b1` / 855, so it is not cut here.

## Base, declared

| file | lines | blob | content sha256 |
|---|---|---|---|
| `Sources/timing-ledger-tests/ClockScenarioReplay.swift` | 56 | `[product blob]` | `4ed363da...` |
| `Sources/avsync-golden-tests/AVSyncGoldenChecker.swift` | 60 | `[product blob]` | `45068d51...` |

Both verified in the desk's box before cutting: blob and line count match the card.

## What changed

`bitsDouble` returned `Double` and turned an unparsable `ptsBits` / `nowBits` / `fdBits` / `waitBits` into NaN.
NaN compares unequal, so a broken fixture printed a product `FAIL` row: a wrong verdict in the safe direction,
which is still a wrong verdict. It now returns `Double?`, and each caller emits
`INSTRUMENT-ERROR <case> tick <i> field=... input=...`, counted in `instrument`, and takes no verdict.

`ClockScenarioResult` gains `instrument`; `runAVSyncGoldens` returns `(pass, fail, instrument)` and its entry
point prints the total and exits **3** when any instrument error occurred, so the run is "green, N instrument
errors" and never plain green.

```
ClockScenarioReplay.swift   hunks=2 added=23 removed=8   patched_sha256 c31078f2...  lines=71
AVSyncGoldenChecker.swift   hunks=4 added=30 removed=12  patched_sha256 da61ed77...  lines=78
```

Measured, not mapped: the hunk counts come from `git diff --no-index` on the applied files. The card maps four
hunks for these two files (2 + 2); `AVSyncGoldenChecker` measures four because the return-type change and its
two callers are three separate sites in a 60-line file.

## Gate A (Linux, done here)

- Both patches apply to the declared bases; the applied files' sha256 are the values above, declared at cut time.
- `swiftc -typecheck` on each patched file (with `GorAVPlaybackCore` built from the lane tree): **0 errors** each.
- The declarations are textually right: `bitsDouble` returns `Double?`, `bitsDouble` no longer fabricates
  `0x7ff8000000000000`, and both call sites emit `INSTRUMENT-ERROR` and `continue`/`return` without a verdict.

## Not claimed

No harness run: the fixtures (`kits/clock-scenarios/scenarios.json`, the avsync goldens) are not in the desk's
copy, so the "PASS/FAIL rows byte-identical" direction is measured on the macOS/CI side, not here. And the
summary line lives in the harness entry points; `ClockScenarioReplay`'s entry point is not among this card's
files, so acceptance 5 is satisfied for `AVSyncGoldenChecker` only - a gap worth the architect's eye.
