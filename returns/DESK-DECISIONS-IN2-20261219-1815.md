# Desk decisions, in2-5-r4: the layer check on the f0d172a7 tree, closed with its gaps

Bridge desk, 2026-12-19 18:15 (+03). Packet `packets/dia-20261219-1758/in2-5-r4`, landed `bd4e0df7`
(2026-12-19 17:58:55), croupier rows `642fc18f` (17:59:01). The desk verified the packet by content on
origin/main: MANIFEST `b5139b22d66a91497109b869d684ac6feec3d582b7f32342f77162a7e1bd6693`, 639 rows, every row's
sha256 and byte count matching the tree.

## Verdict

The card CLOSES. Its measurements stand and two evidence items were declined, so the closure records what was
measured and what was not, rather than waiting for a round the return says it will not produce.

## Accepted from the return

| item | what the lab reported |
| --- | --- |
| exit codes, stub tree | python 0, wrapper 0 |
| exit codes, upward edge | python 1, wrapper 0 |
| exit codes, clean tree | python 0, wrapper 0 |
| stub tree shape | 539 files, 23 targets, 1 warning, 0 failures |
| checker checksum, python | `bb88a5c6c47f40940c70b8cc1458c0501a80c50d0a15c74273c39a139e88fcf6`, the value the card pins |
| checker checksum, wrapper | `621df8f4acd57d551920a96dabc3d32bfdbec72bf6ed584f9b072a77dc93a737`, the value the card pins |

The six exit codes are the point of the card, and they came back in the shape the card asked for: the wrapper
never exits 1, and the upward edge is red only through the python run directly. The two checksums are the values
the card pins, so the lab's run is a run of the bytes that govern here.

## Gaps, recorded as the return stated them and not as a defect

- The raw FAIL and WARN lines were left out of the lab's scoped return. The card asked for them as sets. They
  are not in the return, and the return does not claim they were lost.
- The packet's own launcher was not run, so the tree pins are unproven from the lab's side.

Both are the return's own statement. Neither is counted against the lab, and neither is written up as a failure
of the run.

## What the gaps leave unproven, and who holds it now

The launcher's 28 assertions are unproven from the lab's side. The desk ran that same launcher on the placed
bytes at 17:58 (+03) and it printed `SELFTEST_OK checks=28 cases=4`, so the tree pins (629 files, 199,224 bytes,
359 empty, `Package.swift` `115612c3`, `LAYER-MAP.md` `fb68b7ad`) and the script pins are established by the
desk's own run on the bytes that landed. That is the desk's measurement, not the lab's, and this record does not
present it as the lab's.

What no run establishes, on either side, is the FAIL set on a tree that actually carries a failing edge outside
the fixture: the packet's tree has none, and the fixture's single line is the only FAIL exercised. That stays an
open question for the lane, not a gap in this card.

## Card state after this decision

in2-5-r4 is closed. The next in2 card is `in2-7-r2`, cut 2026-12-19 18:10 (+03): one vector per refusal branch of
the demuxer admission policy, eight reachable branches with their lines and strings, and the ninth reported as
unreachable at this pin with its two supporting lines.
