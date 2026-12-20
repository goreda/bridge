# fetch-without-deadline

Project: middots. Kind: measure.

One claim: five of the slice's seven network calls can wait forever. The slice carries seven `fetch(` call sites -
`app.js:1292`, `:1322`, `:2333` and `sync.js:214`, `:265`, `:353`, `:375` - and exactly one deadline: `probeSync` builds
an `AbortController` at `sync.js:545`, arms it for 5000 ms at `:546` and passes the signal at `:548`. One more site can
inherit a deadline from its caller: `app.js:1292` takes `signal` as a parameter and passes it into the fetch options at
`:1293`, but the module that calls it, `admin-probe.js`, is imported at `app.js:3` and is not in this slice, so whether
that call has a deadline is not measurable here. The remaining five - `app.js:1322`, `app.js:2333`, `sync.js:265`,
`sync.js:353`, `sync.js:375` - pass no signal at all.

## The numbers, each recomputed in this run from the shipped files

| what | value |
| --- | --- |
| `fetch(` call sites in the slice | 7 |
| sites that build their own deadline | 1, `sync.js:545-:548`, 5000 ms |
| sites that take a signal from a caller | 1, `app.js:1292`, whose caller is not in the slice |
| sites that pass no signal | 5 |
| `AbortController` occurrences in the slice | 1 |

## What this card does not say

It does not say any of the five calls hangs in practice, and it does not say the slice's authors meant a deadline
everywhere: the one place that has one is the reachability probe, where a hung request would be indistinguishable from an
offline machine. It says that for the other five a stalled server or a dropped connection has nothing to end it, which is
the fact a reader needs before treating a slow sync as a slow network.

The slice files ship whole - `app.js` and `sync.js` at lane `6db9794`, bytes and sha256 in `files/pins.tsv` - so the seven
sites, the one controller and the five sites without a signal are checked against the packet's own bytes. Reverse arms:
`files/fixture/arm1` adds a signal to `app.js:1322`, `files/fixture/arm2` deletes the 5000 ms timer at `sync.js:546`; each
must turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
