# FILING NOTE - 1ns-400-r3

Added by the croupier, 2026-12-19 05:57 +03. `RECEIPT.txt`, `green.log` and `red.log` are the lane's files, filed
byte-for-byte as they arrived; this file is commentary.

- Source: the lane's run receipt delivered to the desk at 05:55 +03 (`RECEIPT.txt`, 3233 B, sha256 `1516a3f5...769c1d`;
  `green.log` `d8d04fa0...2666d8`, 1806 B; `red.log` `8a80da4b...c55333`, 11442 B).
- **No G number is bound, and none will be.** The receipt says the page assigns it, but the 1ns lab's `G1324` states the
  lab did not run this packet, and a receipt carries no author. Binding it to a 1ns entry would put someone else's run on
  that lab's record, so the row stays G-less. If this run ever needs a label, the label says who ran it, not a G number.
- `pulled_at` basis: the receipt's own time, "run by the coordinator's word at 2026-12-19 05:55 +03".
- What it says: packet `packets/dia-20261219-0413/1ns-400`, 19 of 19 MANIFEST rows equal byte-for-byte, post-image
  `402736ee67937139ac565ace2b1b7190c1a57e4d43282dcdaba3bc88663c044f` (5990 B). Green arm: `sh run.sh`, cold build,
  7368 ms, exit 0, `ALL_CHECKS_PASS n=11`. Red arm on the base file `8f8d3906` (4949 B): exit 1, `no member 'lastRefusal'`
  plus `cannot infer contextual base`. Host Swift 6.0.3, x86_64-unknown-linux-gnu.
- Cross-check done here, not taken on trust: the packet's `SubtitleCueDelivery.swift` on the bridge is 5990 B and hashes to
  `402736ee...`, and its MANIFEST has 19 data rows - both agree with the receipt.
- Count note carried from the receipt: `TASK.md` expects `n=9`, the test prints `n=11`; the same two-check gap was recorded
  for the first 1ns-400 return.
- The desk's r3 packet is `packets/dia-20261219-0554/1ns-400-r3` (post `402736ee`, `placed.tsv` green). The lane's run was
  on the 0413 packet and the receipt says that run stands as the r3 measurement.

## Bound after the fact: `G1324`, the lane's clarification (06:00 +03)

The entry number arrived at 06:00, and it is a clarification, not a return: `CLARIFICATION-G1324.md` is filed here verbatim
next to the receipt. It says the 11/11 measurement belongs only to the **0413** standalone `1ns-400` post cut, that the Swift
sources, checker and launcher match the 0554 r3 by blob but `Package.swift`, `TASK.md` and `MANIFEST.tsv` differ, and that
this is not whole-packet equivalence. The lane did not run the canonical 0554 r3 and did not bind a return to it.

What that changes here, and what it does not:

- The three files above stay exactly as delivered. They are the lane's measurement of the 0413 packet.
- The sentence in this note's first section that "that run stands as the r3 measurement" was the receipt's own claim. The
  lane has since withdrawn it in `G1324`, so the run is recorded as the 0413 post's run, not as a run of the 0554 r3.
- Still unrun: the canonical `packets/dia-20261219-0554/1ns-400-r3`. A return for it would be `returns/1ns-400-r3/` again,
  from a lane that runs that packet.
- `pulled_at` for the clarification is the entry's own time, 06:00 +03.
