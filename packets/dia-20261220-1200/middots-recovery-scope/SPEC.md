# middots-recovery-scope

Project: middots. Kind: guard.

One claim: a recovery record's profile scope is the sha256 of `middots-recovery-scope:` plus the sync token and never
the token itself (`sync.js:74`), a write with no scope returns before anything is stored and stamps the scope on the
record it writes (`sync.js:98`, `sync.js:99`, `sync.js:100`), and every read path filters by that scope - confirm
(`sync.js:126`), status (`sync.js:150`) and acknowledge (`sync.js:163`) - so one profile's records are never confirmed,
shown or acknowledged under another. The scope function itself is `sync.js:69`.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The seam

- `sync.js:69` - `async function profileScope() {` - the one place the scope is derived.
- `sync.js:74` - the digest over `'middots-recovery-scope:' + t`; the token is an input, never the stored value.
- `sync.js:98`, `sync.js:99`, `sync.js:100` - `recPut` reads the scope, returns when there is none, then stamps it.
- `sync.js:126` - `confirmRecovery` skips a record whose scope is not this profile's.
- `sync.js:150` - `recoveryStatus` shows only this profile's records.
- `sync.js:163` - `recoveryAcknowledge` skips a foreign record.

## Why it can be wrong today

A recovery record holds unconfirmed piece text: title and lines. If a write could land without a scope, or a read path
could return another profile's records, one account's unsent text would be visible, confirmable or dismissable under
another account on the same device. Nothing in that failure changes an exit code anyone watches: the record is written,
the push drains it, and the owner of the other account never learns the text was theirs.

## Scope, stated

The checker reads `sync.js` as text and matches the constructs the pins name. It does not run the app, does not exercise
indexedDB, and does not establish that no other code path writes a record: it establishes that these lines do what the
claim says, at these line numbers. Whether a record written by an older build, before the scope existed, is read or
ignored at runtime is UNPROVEN by design - the comment at `sync.js:66-67` says legacy records stay stored and unseen,
and that sentence is not measurable by reading.

## What the run proves

Four cases: the pins sit on the lines they name; the claim holds on the tree as it stands; a copy of the tree is green;
and a red arm that flips exactly one thing - the confirm filter's comparison at `sync.js:126` - turns exactly one check
red. A checker that cannot fail is not a checker.
