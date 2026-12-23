# implement-expire-is-idempotent

`expire(now:)` cuts the interval samples by walking from `firstCompleted`, which never advances, so the same `now`
applied twice walks the same cumulative distance twice: the architect measured 9 -> 1 interval samples on the second
call. The pts path is unaffected (absolute completion-time filter).

- `SPEC.md` - the claim, its lines, the base and the three acceptance clauses.
- `files/witness-main.swift` - the test the rig runs on the Swift target.
- `bash run.sh` - the desk's own measurement: shape capture green, each arm red on its own check alone.

The acceptance is the rig's Swift run, not a model run of the shipped source.
