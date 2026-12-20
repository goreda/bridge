# reserve-link-delivery-indeterminate

Project: middots. Kind: measure.

One claim: a delivery that throws becomes a named refusal, and the routes record that refusal twice. `magic-link-core.mjs:51`
awaits `deliver(...)` inside a `try`, and `:52` turns any throw into `{accepted:false, reason:'delivery indeterminate'}`. The
routes read that value at `:134` and, inside the guard, write a log line at `:137` and a stored row at `:138` through the
registry. Five of the seven transport call sites - `:126`, `:263`, `:319`, `:356`, `:389` - sit inside a `deliver` callback and
therefore get that treatment. Two do not: `:171` (`/status`) and `:248` (the `gone` notice) are outside any reservation.

## The numbers, each recomputed in this run from the shipped files

| what | value |
| --- | --- |
| `mail(` transport call sites | 7, at `:126`, `:171`, `:248`, `:263`, `:319`, `:356`, `:389` |
| inside a `deliver` callback | 5 |
| outside it | 2, `:171` and `:248` |
| what a throwing deliver becomes | `{accepted:false, reason:'delivery indeterminate'}` at `core:52` |
| records written for it | 2, a log line at `:137` and a stored row at `:138` |

## This card corrects an earlier one

The desk cut `mail-failure-has-no-outcome-line` from the ten-file lane slice and said the seven transport sites have no
outcome line of their own, with the reservation path named as the one leg it could not measure because `reserveLink` was not
in the slice. With the full export the answer is not "short by one": five of the seven are inside the reservation and are
recorded twice, and only `:171` and `:248` are outside it. The earlier card is not edited - it is a packet with its own
manifest - and this card carries the corrected count in its own name.

## What this card does not say

It does not say `:171` or `:248` are wrong to throw: each is a single-purpose call whose failure the caller reports. It says
where a transport failure is recorded and where it is not, which is the fact a reader needs before reading an empty log as a
quiet day.

Both files ship whole. Reverse arms: `files/fixture/arm1` makes the catch rethrow, `files/fixture/arm2` removes the stored
row at `:138`; each must turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
