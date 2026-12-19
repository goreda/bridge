# gor-q-clamp-01: the quantiser is clamped where it is set, and the clamp is visible

Cut 2026-12-19 22:45 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

The quantiser is clamped on one line inside the writer. This card pins that line and the writer, and asks for
the clamp boundary to be shown from both sides.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `q1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1271` | `local g_quant = clamp(SDR_STATE.sm.SETTLE_DEADBAND_RAMP * math_abs(SDR_STATE.adapted_gamma), 0.001, 0.005)` | target (the clamp) |
| `q2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1141` | `function SDR_STATE.write_gamma(now)` | caller (the writer that reaches it) |

The desk cannot check these against a tree of its own: the bridge carries an older copy of these files and
the pinned lines do not land on these anchors there. `files/check_pins.py --tree DIR` is the mechanism for
that check, and `run.sh` proves it on a two-line fixture; run it against your tree and a row whose line
does not carry its anchor is refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin
error with your own line number.

## What the receipt must show

- Three values asked through the writer: below the lower bound, at it, and above the upper bound, with the value
- set and the value applied printed for each.
- The applied value must equal the clamped value in all three cases; a case where the applied value is the raw one
- is the finding.
- The line the clamp lives on, and the two bounds it names, so the receipt shows the boundary rather than
- describing it.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
