# gor-cut-gamma-nit-01: a cut measurement names its gamma and its NIT

Cut 2026-12-19 22:25 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

The HDR path already emits a cut note. This card pins the note, its emitter, the apply function and its
callers, and asks for a receipt that shows a cut measurement carrying the gamma and the NIT it was measured
under, on the SDR side as well as the HDR side.

## Pins

The architect read these off the delivery tree at cut time (tip `8b43da40d8c04a4244a95390938519bcebe9e5b7`, fetched 2026-12-19 22:17 +03),
each with the anchor text that sits on the line, so a reader can check a row without opening the tree.
`files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note. Where the
anchor is a bare function name or key name, that is the symbol the architect pinned, not the line's
whole text.

| pin | file:line | anchor on that line | role |
| --- | --- | --- | --- |
| `c1` | `mpv/scripts/photon.lua:5620` | `HDR_STATE.cut_note` | measurement (the existing note) |
| `c2` | `mpv/scripts/photon.lua:5659` | `cut_emit` | target (the emitter) |
| `c3` | `mpv/scripts/photon.lua:5679` | `HDR_STATE.apply` | target (the apply) |
| `c4` | `mpv/scripts/photon.lua:5723` | `HDR settle_ramp` | caller (the HDR ramp path) |
| `c5` | `mpv/scripts/photon.lua:5903` | `HDR_STATE.apply caller` | caller (caller 1) |
| `c6` | `mpv/scripts/photon.lua:5959` | `HDR_STATE.apply caller` | caller (caller 2) |
| `c7` | `mpv/scripts/photon.lua:1141` | `function SDR_STATE.write_gamma` | target (the SDR side) |
| `c8` | `mpv/scripts/photon.lua:1230` | `settle_ramp` | caller (the SDR ramp path) |

The desk did not verify these against its own copy: the bridge's photon copy is a different revision
and the line numbers do not land on these anchors there, so the pin is taken as given and the receipt
is what settles it. If a row does not land on its anchor in your tree, say so with your own line
number and the revision you read.

## What the receipt must show

- One emitted cut line per surface, each carrying the gamma and the NIT it was measured under, and the call site
- that produced it.
- A second run at a different gamma, so the emitted numbers are shown to follow the setting rather than being
- printed constants.
- If the note cannot carry a field, say which field is missing and where it would have to come from; a cut line
- without its basis is the finding, not a pass.

## Accept

- Every pinned row is named in the receipt by its file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
