# gor-export-speed-01: the export cost lines are the numbers, and the encoder call is the path

Cut 2026-12-19 22:30 (+03). For: the gor lane. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the change you made at each pinned
line, and the before/after number from the same session. Claim time: your first line.

## What this card asks for

Two lines print the export cost per frame, one function frames the job, and one C entry sends the frame to the
encoder. This card pins all of them, so a speed receipt names the line each number came from and the call that
produced it. It also closes a desk defect: an earlier card of ours put a ceiling on each stage and called the sum
covered. Two stages under their own ceilings do not make the sum under a combined ceiling, and this card asks for
the sum against the sum.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time (indentation is not
carried). `files/pins.tsv` is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `e1` | `Sources/gor/Export/MpvSource.swift:374` | `log(String(format: "render cost frames=%lld last%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))` | measurement (the last%d cost line) |
| `e2` | `Sources/gor/Export/MpvSource.swift:399` | `log(String(format: "render cost frames=%lld final%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))` | measurement (the final%d cost line) |
| `e3` | `Sources/gor/Export/MpvSource.swift:297` | `public func frames(job: ExportJob, deliver: (ExportRGBA64Frame) throws -> Void) throws {` | caller (the frame loop) |
| `e4` | `Sources/gorencode/gor_export.c:552` | `if ((rc = avcodec_send_frame(e->enc, f)) < 0) return stoperr(e, err, "encoder send", rc);` | target (the encoder call) |
| `e5` | `Sources/gorencode/gor_export.c:527` | `int gor_export_send(GorExport *e, const uint8_t *const planes[3], const int strides[3], int64_t pts, char *err, int errlen) {` | target (the send function) |
| `e6` | `Sources/gorencode/gor_export.c:596` | `int gor_export_send_rgba64_sized(GorExport *e, const uint8_t *rgba, size_t len, int stride, int in_w, int in_h, int64_t pts, char *err, int errlen) {` | caller (the entry point) |

The desk cannot check these against a tree of its own: the bridge carries no copy of these two files.
`files/check_pins.py --tree DIR` is the mechanism for that check, and `run.sh` proves it on a two-line fixture; run
it against your tree and a row whose line does not carry its anchor is refused as `ANCHOR_NOT_ON_LINE`. If a row
does not land, report it as a pin error with your own line number.

## What the receipt must show

- One export run's numbers, each with the line it was printed from: frame-step, render, readback, decode, convert,
  encode-call, encode, handoff and mux, plus the frame count the run covered.
- The same workload measured before and after the change, from the same session, so the difference is attributable
  to the change and not to a different clip or a different frame count.
- A combined budget stated as a combined number: the sum of the stages you claim to have moved, against the
  combined ceiling you claim, and separately each stage against its own. A receipt that shows only per-stage
  ceilings has not answered this card.
- Which of the two cost lines (the last%d line or the final%d line) each number came from, since they print the
  same fields at different points in the run.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- The combined number is shown next to the combined ceiling, and a case where each stage passes but the sum does
  not is reported as a failing combined budget, not as a pass.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
