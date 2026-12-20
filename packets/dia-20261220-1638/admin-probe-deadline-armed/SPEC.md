# admin-probe-deadline-armed

Project: middots. Kind: guard, not a defect claim.

One claim, and it is a guard: the one fetch site in the slice that takes a caller's signal is armed with a real deadline.
`admin-probe.js:33` builds an `AbortController` per attempt, `:35` arms `active.abort()` for 10000 ms, `:37` passes
`active.signal` into the caller's `request`, `:65` cancels the timer in `finally`, and `:70` returns a stop function that
aborts an in-flight request. The caller at `app.js:1322-1323` passes that signal straight into the fetch options.

This closes the one leg the desk could not measure when it cut `fetch-without-deadline`: that card said five of seven sites
pass no signal and named the admin-probe call site as the one whose deadline lives in a file the slice did not carry. The file is now
carried, and the deadline is there. The five sites without a signal are unchanged by this card.

## The numbers, each recomputed in this run from the shipped files

| what | value |
| --- | --- |
| `AbortController` in `admin-probe.js` | 1, at `:33` |
| deadline | 10000 ms, `:35` |
| signal passed into `request` | `:37` |
| timer cancelled | `:65`, in `finally` |
| stop function aborts an in-flight request | `:70` |

## The evidence that the behaviour is already correct

The behaviour was measured today at export `e64098d` (`admin-probe.js`, 71 lines) and at lane `6db9794` for the caller
side; both files ship in this packet. The red arm is the desk's own mutant, not a defect found in the source: `arm1` removes
the 10000 ms timer at `:35`, `arm2` drops the signal at `:37`. Either one would leave the probe able to wait forever, and
each turns its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
