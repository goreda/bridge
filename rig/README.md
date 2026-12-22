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
