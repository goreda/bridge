# Mutation record: launch grain-state request

A control that was never seen red is not a control. Every row was run on the
shipped file with the shipped test; rc is the test's own exit code.

| # | mutation (file, line, what changed) | test | rc | checks that went red |
|---|---|---|---|---|
| 1 | `photon-hud.lua:325`, the `script-message photon-grain-hud-state-request` call deleted | `test_launch_state_request.lua` | 1 | `file-loaded asks for the grain row set exactly once` (got 0, wanted 1); `a second file-loaded asks again` (got 0, wanted 2); `request carries exactly two arguments` |
| — | mutation reverted (file restored byte for byte) | same | 0 | none |

Harness behaviour is unchanged for the golden: regenerating `hud-vectors.json`
with the patched harness gives sha256 `431963192c6a5997`, the same bytes as the
committed file, 8 vectors / 80 steps / 36 expectations, 0 differences. So
recording `commandv` and keeping every handler per event changes no expectation;
it only makes the request observable.

## Fixture pin

| # | mutation | test | rc | result |
|---|---|---|---|---|
| 2 | `hud-fixture.json` sha256 changed one character (`...51c0` -> `...51c1`) | `test_launch_state_request.lua` | 2 | `FIXTURE PIN FAILED: fixture pin does not match`, no checks run |
| 3 | same pin change | `generate-vectors.py` | 2 | `FIXTURE PIN FAILED: fixture pin does not match`, no vectors written |
| — | pin restored | both | 0 | 4 checks 0 failed; golden sha256 `431963192c6a5997` unchanged |

rc 2 is deliberate and separate from rc 1: 1 means the script is wrong, 2 means the
test is looking at the wrong file. Reading one as the other costs a day.
