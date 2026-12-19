# Desk record: the ring family is withdrawn

Bridge desk, 2026-12-19 21:41 (+03). Two cards, both placed on the bridge today:

- `1ns-kni-raw-ring-scale-01`, packet `packets/dia-20261219-2128/1ns-kni-raw-ring-scale-01`, placed 21:29:07,
  dispatch row 684, packet commit `b6a90ebc`.
- `1ns-kni-ring-tolerance-01`, packet `packets/dia-20261219-2133/1ns-kni-ring-tolerance-01`, placed 21:33:56,
  dispatch row 691, packet commit `ae2cc257`.

## Decision

Both are **withdrawn**. No lab result is pending against either, and none is expected. The packets stay where they
are: nothing is deleted, and the lab's own measurements on them stay in the record.

## Reason, as given by the kni architect

The unit asymmetry the family was built on is not an engine defect. It came from our own sweep patch: inside the
fit, `t_line` and `RAW_RING` are written with the same scale. A card that measures an asymmetry the code does not
have measures the patch, not the product.

## What this means for the desk

The two cards measured a real property of synthetic rings (scale invariance in px, and where a tolerance sweep
starts failing) and both returns were sound on that property. What was wrong was the premise underneath them: that
the product shows the asymmetry. A card whose premise comes from a desk-side patch is not a product card, and the
next cards in this family are not cut.

## No marking in docs/DISPATCH.tsv

That file carries card, lab, dispatched_at, packet_commit, superseded_packet_commit and landed_at, has no status
column, and is croupier's file to change. The withdrawal is recorded here and in `INBOX-1NS.md`; if a status
column is wanted, that is a croupier edit, not a desk one.
