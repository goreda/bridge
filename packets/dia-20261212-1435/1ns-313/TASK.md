# 1ns-313 - the pinned queue next to piece 4675 never receives its request

Block dia-20261212-1435. Size M1. Base: the delivered tree's vendored `wt_server` -
`Resources/vendor/wt_server/wt_server.mjs`, **5,431 lines, 273,974 B, sha256
`5ed005ac61d4a5ce9421001ab86a08f3b0002e10b861e1d53f88fd44e3673b99`** (the digest is the delivery
inventory's own, `architecture/delivery.tsv`, read 2026-12-12 14:34). Two files sit beside it:
`bounded_log.mjs`, `diagnostics.mjs`.

Provenance: the owner's report - the stream stalls at 113 MB and the request for the piece next to the
pinned queue never goes out.

**`4675` is not a code token.** It is a piece index from a run-time log line (`STALL: piece=4675 ...`), so
searching the source for it returns zero by construction. This card does not ask for that search.

## The paths this card measures

- `waitForPiece` **:1002-1048** - how a waiting request is ordered against the pinned queue;
- `put` **:921-932** - where a piece enters the store and where the next request is chosen;
- the stall detector **:1504-1518** - what the server calls a stall, and when it says so.

## The measurement that turns red to green

Given the same piece sequence the owner's log carries:

1. **the stall does not form** - the server's own stall detector (**:1504-1518**) reports no stall for the
   run, and the run completes the sequence;
2. **the request goes out** - the piece next to the pinned queue is requested, proven by the log line that
   names the piece index, not by an absence of errors.

Both are required. A run that completes without ever requesting the neighbouring piece is a different bug
and does not pass this card.

## Red first, on the base

The base run reproduces the stall with the same piece sequence, carries the stall detector's own line, and
shows the neighbouring piece never requested. Without that line there is nothing to turn green, and the
card is not accepted.

## What this card does not do

It does not change the pinned-queue policy: the queue is the owner's design and stays. It makes the request
that policy implies actually leave.

## NOT_RUN

- **Nothing is claimed about the player side.** Whether the player waits correctly is not measured here;
  this card owns the server's request path only.
