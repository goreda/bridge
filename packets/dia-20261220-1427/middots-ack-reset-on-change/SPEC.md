# middots-ack-reset-on-change

Project: middots. Kind: guard.

One claim: an acknowledgement survives only while the record's content is unchanged. `recPut` keeps the previous ack
only when the record's scope matches and its content hash matches, and clears it to null otherwise (`sync.js:102`, where
the false arm is `: null;` and the comment says "changed content re-announces"); the status reader counts a record as
unacknowledged exactly when its stored ack differs from its current content hash (`sync.js:154`); the acknowledgement
path writes the current hash (`sync.js:164`, `sync.js:165`) and only when it differs (`sync.js:165`); and no other line
writes an ack - `rec.ack =` occurs once, at `sync.js:102`, and `ack: h` occurs once, at `sync.js:165`; `sync.js:153`
echoes the ack and `sync.js:154` counts it, and neither writes one.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## Why the failure hides

Every other guard in this file fails loudly: a record written without a scope is invisible and the write is refused, a
foreign record is skipped, a failed transaction sets `recBroken`. This one fails in the safe direction. If `recPut`
preserved an ack across a content change, the store would look calm - `recoveryStatus` would report nothing
unacknowledged - and the edited text would never re-announce, so the owner would never be told there was anything to
push. A stale ack concealing an unapproved edit is worse than a loud refusal: nothing goes red, nothing is counted, and
the only copy of the edit is the one that will not be sent.

## The two readers

`recoveryStatus` (`sync.js:154`) and `recoveryAcknowledge` (`sync.js:165`) must answer the same question the same way,
or the owner sees "all acknowledged" while the acknowledgement path keeps finding work. The card pins both to one
predicate, `(r.ack ?? null) !== ` with the current content hash on the right, and pins the only ack write to
`sync.js:165`.

## What the run proves

Seven checks on the tree as it stands, then two arms: a red arm that drops the content-hash comparison from
`sync.js:102` - the change made the wrong way round - which must turn exactly the check that owns that leg red, and a
control that edits a comment only, which must stay green. A fixture that cannot fail is not a fixture, and a control that
cannot stay green cannot tell a firing fixture from a broken one.
