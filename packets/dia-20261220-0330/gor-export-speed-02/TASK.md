# gor-export-speed-02: does the cost line name the same frame the stored pair does, and do the stages sum to the frame?

Cut 2026-12-20 03:31 (+03). For: in2. Class: product card (real product slice; the lines are the delivered
tree's, not a fixture the desk wrote). Accountable: the player lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

Two places carry the last frame's cost. The log line at `p1` prints the frame count as `last%d` from `c.frames`
and every stage's per-frame cost beside it; the stored pair at `p2` keeps `lane.frames` and `lane.ms` under
`lastLaneFrames` and `lastLaneMs`. The same two quantities therefore leave the code under two names, and the
question is whether they are the same frame's numbers and whether the stages the line prints add up to the frame
cost it prints.

`gor-export-speed-01` is a different card and is cut; this one asks the labelling and the arithmetic, not the
stage attribution.

Pins, read off the delivered tree `55175f4fe` (`archive/gor/Sources/gor/Export/MpvSource.swift`):

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `archive/gor/Sources/gor/Export/MpvSource.swift:374` | `log(String(format: "render cost frames=%lld last%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))` | caller |
| `p2` | `archive/gor/Sources/gor/Export/MpvSource.swift:399` | `lastLaneFrames = lane.frames; lastLaneMs = lane.ms` | target |

`files/pins.tsv` is the same table in machine form.

## What the receipt must show

- One export run's cost line, printed whole, with the frame count it names and the `last%d` value in it.
- The stored pair read after the same run: `lastLaneFrames` and `lastLaneMs`, with the frame count they name.
- Whether the two name the same frame: the frame index each carries, and the difference if there is one.
- The sum of the per-stage costs the line prints against the frame cost it prints, with the residual, so a stage
  that is counted twice or not at all shows up as a number.
- The same three numbers for the first frame, the middle of the run and the last frame, so a first-frame or
  last-frame effect is visible rather than inferred.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is `files/pins.tsv` (the 2 rows), `files/check_pins.py` and `run.sh`; no product
file and no product bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed number or line.
- The compile status is stated for the tree you read.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
