# middots-wipe-marker-binding

Project: middots. Kind: guard.

One claim: an unknown-wipe marker binds to the account by the sha256 of the active sync token and never by the token
itself (`wipe-recovery.js:14`), a marker bound to another account is notice-only on this one and never a block
(`wipe-recovery.js:65`), and a successful wipe clears only a marker that is absent, dismissed, or bound to the account
whose wipe succeeded - a foreign undismissed marker survives (`wipe-recovery.js:104`).

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The seam

- `wipe-recovery.js:14` - `async function accountHash() {` - the one place the account binding is derived, from
  `token()` through `crypto.subtle.digest('SHA-256', ...)`.
- `wipe-recovery.js:65` - `if (m.v === 2 && m.account) {` - the branch that decides block against notice.
- `wipe-recovery.js:104` - `keep = !(m.v === 2 && m.account && account && m.account === account);` - the rule that
  decides whether a marker survives a successful wipe.

## Why it can be wrong today

The marker is the only record that an earlier wipe's outcome is unknown, and it is bound to an account by a hash rather
than by the token so that a stored marker cannot become a bearer credential. Both halves can fail silently: a payload
that carries `token()` instead of its hash turns the marker into a credential in localStorage, and a clear rule written
the other way round deletes another account's marker on this account's success, which is a recovery record lost with no
error anywhere. Neither failure changes an exit code anyone watches.

## Scope, stated

The checker reads `wipe-recovery.js` as text and matches the named constructs: the hash derivation, the absence of a raw
`token()` in the payload, the block branch, and the keep rule. It does not execute the module, does not run a browser,
and does not measure the server's receipt contract.

## Acceptance (python3 only; no node, no browser, no Swift, no git)

- Green: `CHECKS middots-wipe-marker-binding checks=5 pass=5 fail=0` and `RECEIPT middots-wipe-marker-binding cases=4 pass=4 fail=0`, exit 0.
- Red: the keep rule flipped in a copy that is green first (`m.account === account` -> `m.account !== account`) ->
  `CHECK keep_foreign_and_unparseable FAIL`, `CHECKS middots-wipe-marker-binding checks=5 pass=4 fail=1`, exit 1.
- The count base is the named checks, not files: five checks, each one construct in the file.
- The red arm starts from a green copy: the snapshot is green, so the copy it moves one thing in is that same tree
  copied whole.
- `run.sh <tree>` prints one `CASE <n> name=<name> result=<PASS|FAIL>` line per case, every checker line above it, and
  the closing `RECEIPT` line; it exits 2 with a usage line when the tree argument is missing.

## Limits

- The checker reads text, not behaviour: a construct moved into a helper it does not parse would not be seen, and the
  module is never executed, so no runtime block or notice is measured.
- It reads one file. The caller that writes the intent, the store probe and the server's receipt contract are outside
  this card.
- The claim is about the binding and the clear rule, not about when a wipe is attempted or what the UI shows.
