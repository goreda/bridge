# gor-hud-grain-state-01: the grain HUD state request answers with the state in effect

Cut 2026-12-19 22:25 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

The HUD asks for the grain state and something must publish it back. This card pins the request line, the
file-loaded handler that fires it, and the publisher on the grain side, so the answer can be traced from the
key to the line it prints.

## Pins

The architect read these off the delivery tree at cut time (tip `8b43da40d8c04a4244a95390938519bcebe9e5b7`, fetched 2026-12-19 22:17 +03),
each with the anchor text that sits on the line, so a reader can check a row without opening the tree.
`files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note. Where the
anchor is a bare function name or key name, that is the symbol the architect pinned, not the line's
whole text.

| pin | file:line | anchor on that line | role |
| --- | --- | --- | --- |
| `g1` | `mpv/scripts/photon-hud.lua:325` | `grain hud state request` | target (the request line) |
| `g2` | `mpv/scripts/photon-hud.lua:313` | `file-loaded handler` | caller (fires the request) |
| `g3` | `mpv/scripts/photon-grain.lua:1736` | `state response` | response (receives and answers) |
| `g4` | `mpv/scripts/photon-grain.lua:1545` | `gr_publish_hud_state` | target (publishes the state) |
| `g5` | `mpv/scripts/photon-hud.lua:873` | `F8` | caller (the key that shows it) |

The desk did not verify these against its own copy: the bridge's photon copy is a different revision
and the line numbers do not land on these anchors there, so the pin is taken as given and the receipt
is what settles it. If a row does not land on its anchor in your tree, say so with your own line
number and the revision you read.

## What the receipt must show

- The published state line, printed once, with the grain settings that were in effect when it was requested.
- The path it travelled: the file-loaded handler, the request line, the response side, the publisher.
- One run where the grain settings differ from the previous run, so the published numbers are shown to move with
- them rather than being a constant.

## Accept

- Every pinned row is named in the receipt by its file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
