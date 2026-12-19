# gor-sdr-gamma-write-01: the SDR gamma a caller asks for is the gamma the write path applies

Cut 2026-12-19 22:25 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

Four call sites and a settle-ramp call reach one writer. This card pins the writer, the ramp call and every
caller, so the receipt can show which caller produced the value that was written and that the ramp path and the
direct path agree.

## Pins

The architect read these off the delivery tree at cut time (tip `8b43da40d8c04a4244a95390938519bcebe9e5b7`, fetched 2026-12-19 22:17 +03),
each with the anchor text that sits on the line, so a reader can check a row without opening the tree.
`files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note. Where the
anchor is a bare function name or key name, that is the symbol the architect pinned, not the line's
whole text.

| pin | file:line | anchor on that line | role |
| --- | --- | --- | --- |
| `s1` | `mpv/scripts/photon.lua:1141` | `function SDR_STATE.write_gamma` | target (the writer) |
| `s2` | `mpv/scripts/photon.lua:1230` | `settle_ramp` | caller (the ramp path into it) |
| `s3` | `mpv/scripts/photon.lua:1271` | `g_quant` | target (the quantiser the writer sets) |
| `s4` | `mpv/scripts/photon.lua:1316` | `write_gamma caller` | caller (caller 1) |
| `s5` | `mpv/scripts/photon.lua:6254` | `write_gamma caller` | caller (caller 2) |
| `s6` | `mpv/scripts/photon.lua:6413` | `write_gamma caller` | caller (caller 3) |
| `s7` | `mpv/scripts/photon.lua:7342` | `write_gamma caller` | caller (caller 4) |

The desk did not verify these against its own copy: the bridge's photon copy is a different revision
and the line numbers do not land on these anchors there, so the pin is taken as given and the receipt
is what settles it. If a row does not land on its anchor in your tree, say so with your own line
number and the revision you read.

## What the receipt must show

- For one gamma value asked through the ramp path and one asked directly: the value the writer received, the
- value it wrote, and the call site that produced it, each named by its line.
- The quantiser value the writer set, next to the gamma it came from.
- A case where two callers ask for different values in one session, so the receipt shows which write won and
- names the caller that made it.

## Accept

- Every pinned row is named in the receipt by its file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
