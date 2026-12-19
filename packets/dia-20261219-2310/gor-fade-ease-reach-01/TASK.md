# gor-fade-ease-reach-01: the eased step reaches the target exactly, or stops short by a rounding step

Cut 2026-12-19 23:10 (+03). For: in2. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

A fade computes each step from an easing function and writes it. If the last step rounds short of the target, the
display sits one step away from where it was asked to go. This card asks for the final written value against the
target, and for the step that produced it.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `f1` | `Sources/gor/Controller/Brightness.swift:180` | `fileprivate func fade(to target: Float, stepCount: Int, stepDelay: TimeInterval, completion: (() -> Void)? = nil, terminal: Bool = false) {` | target (the explicit-step fade) |
| `f2` | `Sources/gor/Controller/Brightness.swift:200` | `self.setBrightness(start + (target - start) * ease, terminal: terminal)` | measurement (the step write) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- For one fade: the start value, the target, the step count, and the value written on the last step, with the
- difference between that and the target.
- A case where the difference is not zero, if it is not, and the arithmetic of the last step that produced it.
- A case with a step count of one, so the shortest fade is shown too.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
