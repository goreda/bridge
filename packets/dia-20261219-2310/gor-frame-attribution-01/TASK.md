# gor-frame-attribution-01: each stage's time is attributed to the stage that spent it

Cut 2026-12-19 23:10 (+03). For: in2. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The cost line prints a set of per-frame fields, and the frame loop is the only place that sees all of them. The
question is whether a field's time belongs to the stage that spent it, or whether one stage's cost lands in a
neighbouring field. This card asks for a stage-by-stage attribution that can be checked.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `a1` | `Sources/gor/Export/MpvSource.swift:297` | `public func frames(job: ExportJob, deliver: (ExportRGBA64Frame) throws -> Void) throws {` | caller (the frame loop) |
| `a2` | `Sources/gor/Export/MpvSource.swift:374` | `log(String(format: "render cost frames=%lld last%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))` | target (the cost line it prints) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- For one run, the fields of the cost line next to the work each one claims to time, with the line in the loop
- that starts and stops that measurement.
- A run where one stage is made deliberately slower, and the receipt shows which fields moved and which did not.
- The sum of the fields against the wall time of the run, with the difference stated rather than left implied.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
