# gor-rgba64-entry-01: the sized rgba64 entry checks its stride and width before it sends

Cut 2026-12-19 23:10 (+03). For: in2. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The sized entry takes a buffer, a length, a stride and a width and height. A stride or width that disagrees with
the buffer is the classic way a frame is sent half-read. This card asks whether the entry checks the three against
each other before the send, and what it does when they disagree.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `r1` | `Sources/gorencode/gor_export.c:596` | `int gor_export_send_rgba64_sized(GorExport *e, const uint8_t *rgba, size_t len, int stride, int in_w, int in_h, int64_t pts, char *err, int errlen) {` | caller (the entry point) |
| `r2` | `Sources/gorencode/gor_export.c:527` | `int gor_export_send(GorExport *e, const uint8_t *const planes[3], const int strides[3], int64_t pts, char *err, int errlen) {` | target (the send it reaches) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- A call whose length is smaller than stride times height, and what the entry returns, with the line that decides
- it.
- A call whose stride disagrees with the width, and what the entry returns.
- A correct call, so the refusals are shown against a pass rather than in isolation.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
