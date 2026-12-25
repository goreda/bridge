# W-gdb-040 seek determinism digest kit
> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.

state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-040

```packet-json
[product source removed 2026-12-25: 74 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the same seek sequence must produce the same decisions every run; nondeterminism here ships as flaky seeks that no single-run test catches.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: scripts/ci/seek-determinism.sh (sha256_8 31adea08, whole file below) - the existing back-to-back digest compare; seek-contract-tests (84 checks) per the harness map.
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
### scripts/ci/seek-determinism.sh (sha256_8 31adea08, lines 1-137 of 137)
```sh id=source1
[product source removed 2026-12-25: 130 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"seekSequence":[0.0,1.5,2.96,0.5],"digestFields":["target","anchor","reset","resume","decision"],"expect":"run1.digest == run2.digest"}
```

```text id=actual_run_log
runner HEAD=a34e2cd96b6825932a196424a17cc62962e910a7
runner git status --porcelain --untracked-files=all: ''
runner command=bash scripts/ci/seek-determinism.sh
KIT run1 vs run2: SEEK-DETERMINISM PASS digests=4 byte-identical
KIT negative control (seeded rng, expect drift):
FAIL drift step=2 field=anchor run1=2000000 run2=1500000
FAIL drift step=2 field=reset run1=1 run2=0
FAIL drift step=2 field=resume run1=2000000 run2=1500000
FAIL drift hash run1=['DIGEST-HASH v1 sha256=6d99793078a0a8f7fbba5094ba89f36afde09fb9f0882ff28f63aa387fe4acbf'] run2=['DIGEST-HASH v1 sha256=5f4c432bd7bdc4b62e2cedc44650ddfd078bf4fd46e3ee8b85a567834cfe7a01']
KIT PASS (negative control detected)
SEEK-DETERMINISM PASS digests=125 byte-identical
REAL_LEG rc=0

runner rc=0
```
