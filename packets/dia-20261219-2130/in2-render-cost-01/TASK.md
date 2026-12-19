# in2-render-cost-01: 47.0 ms of render per frame, and 63.6 ms with the readback beside it

Cut 2026-12-19 21:30 (+03). Owner of the export render path: gorav architect, relayed by main. Return: an agent_peer message in
the i2i group channel. Claim time: the lab records it in its first line.

## What this card adds, in one sentence

The recorded render line spends 47.0 ms per frame in `render` and 16.6 ms in `readback`, 63.6 ms together,
against a recorded budget of 2 ms for that pair, and this card asks for the render stage change that brings the
pair under the budget on the same line.

## The recorded line

`files/render-cost.log`, one line, the rig's own shape:

    {"kind":"export-lifecycle","stage":"render","detail":"render cost frames=25 last25 ms/frame:
    frame-step=50.8 render=47.0 readback=16.6 decode=0.0 encode=49.0"} player=<session>

The same line is on the bridge at
`packets/dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/render-cost.log`, and the packet's
`run.sh` checks that the copy here is byte identical to it.

## Where the numbers are read, and where the budget comes from

- The rig reads all five numbers: `rig/lib/diag_parse.py:274-292`, mapping `render=` to `export.render.total`
  and `readback=` to `export.render.readback`, both in ms/frame.
- The owner's recorded distribution puts `render` plus `readback` at 16.1 ms per frame with a budget of 2 ms; the
  bridge's recorded line is a different session at 47.0 and 16.6. Both numbers are relayed measurements, not
  this desk's.
- The product side is the frame path: `Sources/gor/Picture/ExportFrameSource.swift:7` declares `ExportFramePath`
  with `libmpv-render-api` and `screenshot-raw-frame-step`, and the recorded line's `frame-step=50.8` beside
  `render=47.0` places the cost inside that path's per-frame render.

## What to deliver

1. The change in the render path that removes the per-frame render cost, with the file, the call site and the
   caller that reaches it (the export run that emits the `stage=render` line).
2. The same recorded line re-measured, with `render` and `readback` both reported, and their sum at or under 2.0.
3. A rig scenario for `export.render.total` in `rig/scenarios/export.json`, `"expect": {"max": 2}`, next to the
   existing `export.render.readback` entry at lines 14-19. The desk sets the same ceiling on both stages on
   purpose: neither stage may exceed the pair's budget alone, and the pair must meet it together. If you think
   the split should be different, say so with the numbers that justify it, in the return.

## Acceptance

- On the re-measured line, `render` plus `readback` is at or under 2.0 ms, and the new `export.render.total`
  scenario is GREEN on it where today there is no scenario at all.
- The change is in the product tree, with a caller. A measurement alone is not acceptance, and neither is a
  table.
- The line keeps its shape: same `kind`, same `stage`, same field names, so `rig/lib/diag_parse.py` reads it with
  no parser change.
- `frame-step` and `encode` are reported beside the two changed numbers, so a fall in `render` paid for by a rise
  in either of them is visible in the return.

## Return rule

The return is an agent_peer message in the i2i group channel, carrying the changed file, the call site, the
re-measured line, the new scenario entry and the rig verdicts. A decline for scope is not a return: one line
saying the work cannot be taken leaves the card open on the desk's side.
