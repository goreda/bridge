# parent-message-path-cannot-run

Project: middots. Kind: measure.

One claim: the page registers a `message` listener that cannot run its own body. `app.js:1043-1046` declares `onMsg`, whose
whole body is `const m = e.data;` and the guard at `:1045` `if (e.source !== window.parent || !m || true) return;` - the
trailing `|| true` makes the condition always true, so the handler returns on every event. The listener is added at `:1047`
and removed at `:1051` like any live path, and the pin it would have driven is driven only by `resize` at `:1048` and the six
timers at `:1049`.

| what | value |
| --- | --- |
| the handler | `:1043` `const onMsg = (e) => {` |
| the guard | `:1045` `if (e.source !== window.parent \|\| !m \|\| true) return;` |
| statements in the handler body | 2 (`:1044`, `:1045`), the second an unconditional return |
| the listener | `:1047` added, `:1051` removed |
| other callers of `pin` | `:1048` `resize`, `:1049` six `setTimeout`s |

The question: was the parent-message path meant to drive `pin`, or is the `|| true` the whole intent - and either way, should
a listener that cannot act stay registered?

## What this card does not say

It does not say a resize message was ever sent by the parent page, and it does not name the fix (removing the clause and the
listener are different answers). It does not touch the scroll pinning itself, which `:1048-1049` drive. It reports that the
guard's last clause is the constant `true`, that the handler's only other statement cannot be reached with any effect, and
that the listener is registered and removed as if it worked.

The scope is desk-read: this slice is `app.js` lines 1,025-1,057 of the 3,220-line file at `e64098d5`, shipped whole in the
range, with the file's own sha256 in `files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` drops the constant clause,
`arm2` removes the listener registration.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
