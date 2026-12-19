# gor-cost-lines-agree-01: the last-frame cost line and the final cost line agree at the end of a run

Cut 2026-12-19 23:10 (+03). For: in2. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

Two lines print the same fields at different points: one for the last frame delivered, one as the final summary.
If they disagree at the end of a run, a reader who trusts one gets a different number from a reader who trusts
the other. This card asks for both lines from one run, side by side.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `k1` | `Sources/gor/Export/MpvSource.swift:374` | `log(String(format: "render cost frames=%lld last%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))` | target (the last%d line) |
| `k2` | `Sources/gor/Export/MpvSource.swift:399` | `log(String(format: "render cost frames=%lld final%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))` | measurement (the final%d line) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- Both lines from the same run, verbatim, with the frame count each reports.
- Field by field: the same value, a different value, or a field present in one and not the other, for every field
- the two lines print.
- A run of a length where a single frame's cost could shift the average, so a disagreement is shown to be real
- rather than rounding at a two-frame run.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
