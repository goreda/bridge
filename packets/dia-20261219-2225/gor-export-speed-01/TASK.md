# gor-export-speed-01: the export render cost lines are the numbers, and the encoder call is the path

Cut 2026-12-19 22:25 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at
each pinned line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

Two lines print the render cost per frame; one function frames the job and one C entry sends the frame to the
encoder. This card pins all of them so a speed receipt names the line each number came from and the call that
produced it.

## Pins

The architect read these off the delivery tree at cut time (tip `8b43da40d8c04a4244a95390938519bcebe9e5b7`, fetched 2026-12-19 22:17 +03),
each with the anchor text that sits on the line, so a reader can check a row without opening the tree.
`files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note. Where the
anchor is a bare function name or key name, that is the symbol the architect pinned, not the line's
whole text.

| pin | file:line | anchor on that line | role |
| --- | --- | --- | --- |
| `e1` | `Sources/gor/Export/MpvSource.swift:374` | `render cost frames=` | measurement (cost line 1) |
| `e2` | `Sources/gor/Export/MpvSource.swift:399` | `render cost frames=` | measurement (cost line 2) |
| `e3` | `Sources/gor/Export/MpvSource.swift:297` | `frames(job:deliver:)` | caller (the frame loop) |
| `e4` | `Sources/gorencode/gor_export.c:552` | `avcodec_send_frame` | target (the encoder call) |
| `e5` | `Sources/gorencode/gor_export.c:527` | `gor_export_send` | target (the send function) |
| `e6` | `Sources/gorencode/gor_export.c:596` | `gor_export_send_rgba64_sized` | caller (the entry point) |

The desk did not verify these against its own copy: the bridge's photon copy is a different revision
and the line numbers do not land on these anchors there, so the pin is taken as given and the receipt
is what settles it. If a row does not land on its anchor in your tree, say so with your own line
number and the revision you read.

## What the receipt must show

- One export run's numbers, each with the line it was printed from: per-frame wall, render, readback, encode and
- sws, plus the frame count the run covered.
- The same workload measured before and after the change, from the same session, so the difference is attributable
- to the change and not to a different clip or a different frame count.
- A combined budget stated as a combined number: two stages each under their own ceiling do not make the sum
- under a combined ceiling, and the receipt must show the sum against the sum.

## Accept

- Every pinned row is named in the receipt by its file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame or sample count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
