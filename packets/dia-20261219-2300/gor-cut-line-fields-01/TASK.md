# gor-cut-line-fields-01: the emitted cut line carries enough to be re-derived, or the receipt names the missing field

Cut 2026-12-19 23:00 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The HDR side already builds a cut note and emits it. The question is whether what it emits can be re-derived by a
reader: the gamma, the target, the written delta and the position. This card asks for the emitted line's fields
and for the one that is missing, if one is.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `f1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5620` | `function HDR_STATE.cut_note(A, target, written_delta, now_pos, is_cut)` | measurement (the note and its arguments) |
| `f2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5659` | `function HDR_STATE.cut_emit(cl, now_pos)` | target (the emitter) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- One emitted cut line, verbatim, with each field mapped to the argument that fed it.
- A reader's attempt to re-derive the same numbers from the emitted line alone: the arithmetic, and the field that
- was not there if the arithmetic could not be done.
- A second emission at a different gamma, so the fields are shown to carry the setting rather than a constant.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
