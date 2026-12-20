# middots-base-ancestor-guard

Project: middots. Kind: guard.

One claim: a merge never uses another login's ancestor. `setBase` stamps the record with the scope it was written under
(`sync.js:333`); `getBase` refuses before it reads anything when the state is not ready (`sync.js:340`, with the read at
`sync.js:342`), and returns the saved state only when the saved scope equals the current one and that scope is non-empty
(`sync.js:344`), returning null otherwise (`sync.js:344`, the false arm). The stamp is a per-login value - a random UUID
written on adopt (`sync.js:201`) and cleared on leave (`sync.js:325`), read from its own key at `sync.js:181` - and a
ready state requires a non-empty scope (`sync.js:182`).

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## GUARD, NOT A DEFECT CLAIM

The behaviour is already correct on the tree this card names, and the desk's own measurement found no defect here. The
red arm is the desk's mutant of `sync.js:344` - the saved-scope comparison dropped - and the card asks what the guard
prevents, not whether a defect exists. The failure it prevents: a merge that ran against the previous login's ancestor
would treat a stale common ancestor as common and drop one side of a clash without telling anyone, and nothing in the
store would look wrong afterwards.

## What the run proves

Eight checks on the tree as it stands, then two arms from a copy: a red arm that drops the saved-scope comparison at
`sync.js:344` and must turn exactly that check red, and a control that edits a comment only and must stay green. A
fixture that cannot fail is not a fixture, and a control that cannot stay green cannot tell a firing fixture from a
broken one.
