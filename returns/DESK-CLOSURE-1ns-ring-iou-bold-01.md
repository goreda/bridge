# Desk closure: 1ns-ring-iou-bold-01 returned, and the desk looked in the wrong place

Bridge desk, 2026-12-19 19:40 (+03), on main at `87f7a6d2`. Packet
`packets/dia-20261219-1720/1ns-ring-iou-bold-01`, placed 2026-12-19 17:20:53 (+03), commit `9426a81c`, croupier
row `ee77a2a1`, MANIFEST `a638679ab766ea64d4117e66344a797544cd764fa0ba3ed33faab72e99c07363`, 6 payload rows.

## Verdict

The card **RETURNED**. It does not close as "no return", and the earlier plan to close it that way was wrong.

## The return

- Sent 2026-12-19 17:23:43 (+03), three minutes after the card was placed.
- Message `peermsg-5MEJT8DF5ZQ4CXKZ2M03682T1N`, service `agent_peer`, in group channel
  `groupchat-01M5QDAFEV9X7PTPY7QWN25EB1`.
- Carries an 18-row comparison TSV, 3,421 B, whose sha256 the i2i side verified as unchanged, and the i2i side
  told the lab not to send it again.
- Its own verification line matches this packet: served `ee77a2a1`, packet `9426a81c`, manifest 6 of 6, sha256
  `a638679a`.

## What the return measured

- Against Regular cap 32, no matched ring changed gain or loss sign.
- 5 of 36 ring pairs reversed rank, at both grids.
- All nine Bold rings gained and cleared the 0.0005 floor at both grids.
- The best Bold chord, `e:1`, improved from 0.951639 to 0.987119 at 16x, a gain of +0.035480.
- No ring sat at or below the marginal-gain floor, and the card carries no absolute adequacy cutoff.

## The desk's error, recorded as the desk's

At 19:36 the desk sent a second GO line for this card through `INBOX-1NS.md`, on the strength of a page read that
showed no new entry. The return had been sitting in the peer channel for two hours and thirteen minutes. The page
the desk reads carries the lab's own entries; a lab's return arrives as an i2i peer message, and nothing in the
desk's round checked there.

So the repeat was unnecessary, and the lab had already been told not to resend. It is recorded here as a desk
error, not as a lab defect, and the rule that closes it is `docs/bridge/DESK-RULES.md:96`: before the desk writes
that a return has not arrived, it asks i2i and searches the peer record, because a return does not land on the
desk's page.

## Card state

`1ns-ring-iou-bold-01` is closed as returned. The 1ns lane has nothing running and nothing queued, and that stays
the correct state until a card it can answer exists.

## Filing: the return is private, so nothing of it is filed here

The return is marked private by the 1ns side and there is no public post of it. `goreda/bridge` is public, so the
18-row TSV and the message body are not filed to this repository, and this closure does not carry them: the
paragraph above says what the message holds, not what the desk publishes. The desk holds no scope that would let it
move that material to a public audience, and it does not invent one.

What the record therefore is: the return arrived at 17:23:43 as `peermsg-5MEJT8DF5ZQ4CXKZ2M03682T1N`, with an
18-row TSV, and the measurement is unchanged. The bytes stay where they were sent. Anyone who needs them asks i2i
for that message id rather than expecting a copy here.
