# mail-failure-has-no-outcome-line

Project: middots. Kind: measure.

One claim: when the mail service is down, the delivery outcome line is not written, so the log's silence is ambiguous
between "delivered" and "the mail service refused". The transport is `mail()` at `magic-link-routes.mjs:79`, and a non-ok
answer from the mail service throws at `:81` before anything is logged. The one outcome line in the file is
`deliveryOutcomeLine` at `:74`, called from exactly one place, `:127`, and only for a reservation outcome that is missing
or not accepted. The seven transport call sites - `:119`, `:159`, `:226`, `:240`, `:288`, `:325`, `:358` - have no outcome
line of their own.

## The numbers, each recomputed in this run from the shipped file

| what | value |
| --- | --- |
| `mail(` transport call sites | 7, at `:119`, `:159`, `:226`, `:240`, `:288`, `:325`, `:358` |
| non-ok mail answer | throws at `:81`, `mail unavailable` |
| `deliveryOutcomeLine` call sites | 1, at `:127` |
| what `:127` reports | a reservation outcome that is missing or `accepted !== true` |
| outcome lines written on a transport throw | 0 |

## What this card does not say

It does not say the throw is wrong: a mail service that answered non-ok has not accepted the job, and throwing is one
honest way to say so. It says the case the outcome line exists to explain - a delivery that never happened - is the one
case that leaves no line, so a reader searching the log for `magic-link-not-delivered` finds only rejected reservations and
reads the absence of a line as a delivery.

One path is not measurable here: the reservation call at `:119` sits inside the `deliver` callback given to `reserveLink`,
which this slice does not carry. If `reserveLink` turns a throwing `deliver` into `{accepted:false, reason}`, then `:127`
does write a line for that path and this card's count is short by one. The card says so rather than assuming either way.

The file ships whole (375 lines) so every count above is checked against the packet's own bytes. Reverse arms:
`files/fixture/arm1` logs an outcome line before the throw, `files/fixture/arm2` removes the throw; each must turn its own
CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
