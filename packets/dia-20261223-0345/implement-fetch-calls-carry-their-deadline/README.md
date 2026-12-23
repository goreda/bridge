# implement-fetch-calls-carry-their-deadline

Two fetch calls in the middots app have no local bound: `app.js:1389` (counters) and `app.js:2452` (`/state`).
The seat measured this on 2026-12-23; the other five call sites already carry a deadline.

- `SPEC.md` - the claim, its lines, the base and the acceptance.
- `files/witness-main.swift` - the test the lab adapts.
- `bash run.sh` - the desk's own measurement: shape capture green, each arm red on its own check alone.
- `files/receipt.txt` - the two lines a green run prints.

Base is middots main `9148d1f8`, not the release branch: the two patches on `release/session-denial` do not touch
these lines, so the claim holds on main.
