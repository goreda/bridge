# W-gdb-040 seek determinism digest kit
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-040

```packet-json
[product source removed 2026-12-25: 66 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the same seek sequence must produce the same decisions every run; nondeterminism here ships as flaky seeks that no single-run test catches.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: scripts/ci/seek-determinism.sh (sha256 c1bfe018, whole below) - the existing back-to-back digest compare; seek-contract-tests (84 checks) per the harness map.
- real test command: bash scripts/ci/seek-determinism.sh stays green on Linux.

## expected behaviour
a hardened kit: fixed seek sequence run twice through a candidate pipeline, every decision (target, anchor, reset, resume) digested into one comparison hash per run; identical digests required, divergence printed field-by-field; documented byte-exact digest spec.

## exact call site and interface
the existing script (pinned excerpt) is the baseline the kit hardens; digest spec is the deliverable interface.

## behaviour that must not change
the 84 seek-contract checks stay green; synthetic media descriptions only.

## acceptance test (from the product repo)
two runs produce identical digests; a seeded rng in the pipeline produces a field-by-field diff (negative control shown).

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### scripts/ci/seek-determinism.sh (sha256 c1bfe018, lines 1-85 of 85)
```sh id=source1
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"seekSequence":[0.0,1.5,2.96,0.5],"digestFields":["target","anchor","reset","resume","decision"],"expect":"run1.digest == run2.digest"}
```

```text id=actual_run_log
SEEK-DETERMINISM PASS digests=125 byte-identical
```
