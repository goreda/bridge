# rig — the proof rig

Every gor diag package from the owner's Mac is turned into typed records (surface, input, observed value and unit, session, build, source line) kept in `corpus/records.jsonl`; `./rig feed <package>` grows the corpus one package at a time, `./rig run` replays scenario files (a surface plus the range we expect) against it and prints one line per scenario and the coverage table, and one rule holds everywhere: **the simulator speaks from recorded observations; it is not Apple's behaviour** — a surface with no record is reported as no coverage, never as green, and no value is ever guessed.

## Overlay rectangle trace

Run `python3 rig/scenarios/overlay-trace.py TRACE.tsv` from the repository root.
A trace needs a header with `transition`, `box_x`, `box_y`, `box_w`, `box_h`,
`screen_x`, `screen_y`, `screen_w`, and `screen_h`. Extra columns are ignored.
Use the trace's top-left coordinates: x grows right, y grows down. Supply finite
fixed-point decimal coordinates (up to 32 characters each). Dimensions
must be nonnegative. Exact contact with an edge is inside. Each output row
names the transition and, if outside, each crossed edge with its distance in
trace units. `rig/tests/fixtures/overlay-trace/traces.tsv` is a synthetic example.
This reads TSV geometry only. It does not query displays or replay AppKit.

## Where the rig's coverage stops

`GorAVEmbeddedShell` imports AppKit and Metal and is macOS-only: the rig cannot typecheck it, and a
green rig must never be read as covering it. Tonight's one real escape was exactly that class - a
`Double?` passed into a `Double` parameter at `GorAVEmbeddedSession.swift:1317-1318` - and it was
reported as landed off a text gate because nothing in the chain compiled the file. A rig that says
where its coverage stops is worth more than a rig that is silent, because the silence gets read as
coverage. The hole is named here rather than papered over: do not claim the shell is covered.

## A green is green only for what it declares

A green that rests on undeclared stub gaps accepts the next one. So a target's green is only green for
the diagnostics that are declared: the accepted baseline and the declared stub holes are the full list
of what the run did not check, and the count of declared gaps travels with the result - a verdict
without that count is not a verdict, it is a number.
