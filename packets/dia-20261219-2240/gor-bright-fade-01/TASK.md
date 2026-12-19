# gor-bright-fade-01: an abrupt brightness change comes from the fade's own steps or from a path that skips the fade

Cut 2026-12-19 22:40 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

Brightness has a fade with a step count and a step delay, and a setter that writes a value directly. An abrupt
change on screen is either the fade's own step sizing or a caller that never enters the fade. This card pins the
setter, both fade entry points and the line where a step is written, and asks which path produced the change.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `b1` | `Sources/gor/Controller/Brightness.swift:141` | `func setBrightness(_ value: Float, terminal: Bool = false) {` | target (the setter) |
| `b2` | `Sources/gor/Controller/Brightness.swift:177` | `fileprivate func fade(to target: Float, completion: (() -> Void)? = nil) {` | target (fade entry, default steps) |
| `b3` | `Sources/gor/Controller/Brightness.swift:180` | `fileprivate func fade(to target: Float, stepCount: Int, stepDelay: TimeInterval, completion: (() -> Void)? = nil, terminal: Bool = false) {` | target (fade entry, explicit steps) |
| `b4` | `Sources/gor/Controller/Brightness.swift:200` | `self.setBrightness(start + (target - start) * ease, terminal: terminal)` | measurement (the step write) |

The architect listed these call sites by line: 86, 93, 125, 178, 229, 264, 279, each calling `fade(to:)`. Their
literal text was not supplied, so they are pointers, not pinned rows; read them on your tree and report the line
you actually saw.
The harness the architect names is `Tests/Harness/BrightnessFade/`.

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- The call path that produced the change you observed, as file and line, or the statement that every path went
- through the fade.
- The measured duration of the transition and the step count and step delay in effect, next to the line each came
- from.
- A case driven through the fade with explicit steps and a case driven straight at the setter, so the two are
- shown to differ.
- The harness result, with its own exit, and what it does not cover.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
