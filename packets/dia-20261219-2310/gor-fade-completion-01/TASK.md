# gor-fade-completion-01: the completion is called on every path that ends a fade, including the terminal one

Cut 2026-12-19 23:10 (+03). For: in2. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

Both fade entry points take a completion, and one of them carries a terminal flag. A path that ends a fade without
calling the completion leaves a caller waiting. This card asks for each path that ends a fade and whether the
completion ran.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `c1` | `Sources/gor/Controller/Brightness.swift:177` | `fileprivate func fade(to target: Float, completion: (() -> Void)? = nil) {` | target (the default-step fade) |
| `c2` | `Sources/gor/Controller/Brightness.swift:180` | `fileprivate func fade(to target: Float, stepCount: Int, stepDelay: TimeInterval, completion: (() -> Void)? = nil, terminal: Bool = false) {` | target (the explicit-step fade) |
| `c3` | `Sources/gor/Controller/Brightness.swift:200` | `self.setBrightness(start + (target - start) * ease, terminal: terminal)` | measurement (the step write) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- Every path that ends a fade, named by line: the last step, a fade cut short by a new fade, and the terminal
- path, with whether the completion ran on each.
- A case where a second fade starts before the first ends, so the first completion is either called or shown not to
- be.
- The line that calls the completion on each path, or the statement that a path has none.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
