# in2-readback-cost-01: 16.6 ms of readback per frame against a 2 ms ceiling

Cut 2026-12-19 21:26 (+03). Owner of the export render path: gorav architect, relayed by main. Return: an agent_peer message in
the i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

One recorded line says the export render loop spends 16.6 ms of every frame on readback while the rig's own
scenario allows 2, and this card asks for the change that brings the measured number under the ceiling on the
same recorded line.

## The recorded line

`files/render-cost.log`, one line, the rig's own shape:

    {"kind":"export-lifecycle","stage":"render","detail":"render cost frames=25 last25 ms/frame:
    frame-step=50.8 render=47.0 readback=16.6 decode=0.0 encode=49.0"} player=<session>

The same line is on the bridge at
`packets/dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/render-cost.log`; the copy in this packet
is byte identical and the packet's `run.sh` checks that.

## Where the number is read and where it is decided

- The rig reads it: `rig/lib/diag_parse.py:276-284`, the `render cost frames=N last25 ms/frame:` rule, mapping
  `readback=` to the surface `export.render.readback`.
- The rig's ceiling: `rig/scenarios/export.json:14-19`, `"expect": {"max": 2}` on the same surface. Measured
  today, the surface is RED.
- The product side that produces the number is the frame path: `Sources/gor/Picture/ExportFrameSource.swift:7`
  declares `ExportFramePath` with `libmpv-render-api` and `screenshot-raw-frame-step`. The recorded line names
  `frame-step=50.8` beside `readback=16.6`, so the run took the frame-step path, and the readback cost sits in
  that path's per-frame copy.

## What to deliver

1. The change in the export render path that removes the per-frame readback cost, with the file and the call site
   named, and the caller that reaches it (the export run that emits the `stage=render` line).
2. The same recorded line re-measured after the change, `readback=` at or under 2.0, with the other four numbers
   (`frame-step`, `render`, `decode`, `encode`) reported beside it so the change is visible as a move in one
   column and not as a rewrite of the line.
3. Nothing else in the line changes shape: same `kind`, same `stage`, same field names, so the rig's existing
   rule reads it without a parser change.

## Acceptance

- `readback=` on the recorded line is at or under 2.0 ms, and `rig` reports the `export.render.readback` scenario
  GREEN on that line where it is RED today.
- The change is in the product tree, with a caller: the export run that renders the frames. A measurement alone
  is not acceptance, and neither is a table.
- No rig rule change is part of this card: the surface, the rule and the ceiling already exist.
- The other four numbers on the line are reported beside the new one; a fall in `readback` that is paid for by a
  rise in `render` is stated in the return, not hidden.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the changed file, the call site, the
re-measured line and the rig verdict. A decline for scope is not a return: one line saying the work cannot be
taken leaves the card open on the desk's side.
