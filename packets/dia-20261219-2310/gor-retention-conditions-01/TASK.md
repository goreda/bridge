# gor-retention-conditions-01: in the emitted failure line, the three retention conditions are distinguishable

Cut 2026-12-19 23:10 (+03). For: in2. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The retention check is a conjunction of three conditions. A failure that prints only the conjunction leaves a
reader unable to say which one was false. This card asks for a failure per condition and for what the emitted
line says in each.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `t1` | `Packages/gorav/Sources/GorAVMacShell/AudioUnitSink.swift:141` | `registry.attachFaultGraph(rid, graph)` | target (the attach) |
| `t2` | `Packages/gorav/Sources/GorAVMacShell/AudioUnitSink.swift:142` | `registry.reclassify(rid, to: .fault)` | target (the reclassify) |
| `t3` | `Packages/gorav/Sources/GorAVMacShell/AudioUnitSink.swift:143` | `let ok = attached && moved && registry.retentionState(of: rid).retained` | measurement (the conjunction) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- Three failures, one per condition, each with the emitted line verbatim, and whether a reader can tell the three
- apart from what was printed.
- The pass case, so the failure lines are not shown by construction.
- If the emitted line cannot separate them, say which field would have to be added and where the value exists
- already.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
