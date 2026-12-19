# gor-cut-gamma-nit-01: a cut measurement names its gamma and its NIT

Cut 2026-12-19 22:45 (+03). For: 1ns. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

The HDR path already emits a cut note. This card pins the note, its emitter, the apply function and its
callers, and the SDR writer beside them, and asks for a cut measurement that carries the gamma and the NIT it
was measured under.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `c1` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5620` | `function HDR_STATE.cut_note(A, target, written_delta, now_pos, is_cut)` | measurement (the existing note) |
| `c2` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5659` | `function HDR_STATE.cut_emit(cl, now_pos)` | target (the emitter) |
| `c3` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5679` | `HDR_STATE.apply = function(raw_target)` | target (the apply) |
| `c4` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5723` | `HDR_STATE.adapted_peak = SDR_STATE.sm.settle_ramp(HDR_STATE.adapted_peak, raw_target,` | caller (the HDR ramp path) |
| `c5` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5903` | `HDR_STATE.apply(raw_target)` | caller (caller 1) |
| `c6` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:5959` | `HDR_STATE.apply(HDR_STATE.target_nit)` | caller (caller 2) |
| `c7` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1141` | `function SDR_STATE.write_gamma(now)` | target (the SDR side) |
| `c8` | `archive/gor/Resources/vendor/mpv/scripts/photon.lua:1230` | `g = SDR_STATE.sm.settle_ramp(SDR_STATE.adapted_gamma, target_g, dt_step, r_end - now)` | caller (the SDR ramp path) |

The desk cannot check these against a tree of its own: the bridge carries an older copy of these files and
the pinned lines do not land on these anchors there. `files/check_pins.py --tree DIR` is the mechanism for
that check, and `run.sh` proves it on a two-line fixture; run it against your tree and a row whose line
does not carry its anchor is refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin
error with your own line number.

## What the receipt must show

- One emitted cut line per surface, each carrying the gamma and the NIT it was measured under, and the call site
- that produced it.
- A second run at a different gamma, so the emitted numbers are shown to follow the setting rather than being
- printed constants.
- If the note cannot carry a field, say which field is missing and where it would have to come from; a cut line
- without its basis is the finding, not a pass.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
