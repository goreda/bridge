# gor-encoder-send-return-01: a failed encoder send is reported with its code, and a partial send is named

Cut 2026-12-19 23:10 (+03). For: in2. Accountable: the gor lane lead (relayed by main).
Return: a green receipt on this card id, naming the tree revision you built, the answer to the one
question this card asks, and the numbers behind it. Claim time: your first line.

## What this card asks for

The send function returns a status and the caller checks it. What the receipt has to show is that a failure
carries its code out, and that a send which takes only part of a frame is not reported as success. This card asks
for both cases.

## Pins

Each row is the line's own text, read off the delivery tree by the architect at cut time. `files/pins.tsv`
is the same table in machine form: pin, file, line, anchor, role, note.

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `e1` | `Sources/gorencode/gor_export.c:552` | `if ((rc = avcodec_send_frame(e->enc, f)) < 0) return stoperr(e, err, "encoder send", rc);` | target (the encoder call and its check) |
| `e2` | `Sources/gorencode/gor_export.c:527` | `int gor_export_send(GorExport *e, const uint8_t *const planes[3], const int strides[3], int64_t pts, char *err, int errlen) {` | caller (the send function) |

The desk cannot check the pins against a tree of its own. `files/check_pins.py --tree DIR` is the
mechanism, and `run.sh` proves it on a two-line fixture; a row whose line does not carry its anchor is
refused as `ANCHOR_NOT_ON_LINE`. If a row does not land, report it as a pin error with your line number.

## What the receipt must show

- A forced encoder failure, with the error string and the code that reached the caller, and the line that produced
- them.
- A send that accepts less than a full frame, if the interface allows it: what the function returns and what the
- caller sees.
- The success path, so the failure path is not shown by construction.

## Accept

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- The numbers are from one run, and the run names its revision, its workload and its frame count.
- A row that does not land on its anchor is reported as a pin error, with your line number, not worked around.
- No product file, log or private path comes back on the public bridge: the receipt carries numbers and lines.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
