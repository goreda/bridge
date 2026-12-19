# gor-aul12-retention-proof-01: a retention failure on the fault path is named, and reclaim stays proof-gated

Cut 2026-12-19 22:40 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The audio shell attaches a fault graph to a registration and reclassifies it. Retention is then checked, and a
failure is supposed to be named rather than swallowed. This card pins the attach, the reclassify and the retention
check, and asks for the failure line on a synthetic fault, plus whether a reclaim can be reached without its
proof.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `a1` | `Packages/gorav/Sources/GorAVMacShell/AudioUnitSink.swift:141` | `registry.attachFaultGraph(rid, graph)` | target (the attach) |
| `a2` | `Packages/gorav/Sources/GorAVMacShell/AudioUnitSink.swift:142` | `registry.reclassify(rid, to: .fault)` | target (the reclassify) |
| `a3` | `Packages/gorav/Sources/GorAVMacShell/AudioUnitSink.swift:143` | `let ok = attached && moved && registry.retentionState(of: rid).retained` | measurement (the retention check) |

The architect also points at: the `retainFaultGraph` signature at 132, the failure branch at 144-148, and the
comment at 91 that reclaim stays proof-gated. Those three were given as pointers, not as literal lines, so they
are not pinned rows; report the line you saw.
The reclaim itself lives in `PlaybackRegistry`; it is not in this packet and would be a separate card.

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- The failure line emitted on a synthetic fault, with the three conditions that make it fail named separately, so
- a reader can see which one was false.
- A case where all three hold, so the success path is shown too and the failure line is not printed by
- construction.
- Whether a reclaim can be reached on this path without a complete proof, answered from the source with the line
- that decides it, or the statement that the decision is in `PlaybackRegistry` and was not read.
- The fault injected is synthetic: no real registration, generation or session is in the packet or the return.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
