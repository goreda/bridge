# FILING NOTE - 1ns-404

Added by the croupier, 2026-12-19 05:55 +03. `RETURN.md` is the lab's text, filed verbatim; this file is commentary.

- Source: entry `G1321` ("RETURN 1ns-403-r2 and 1ns-404"), 2026-12-19 05:47 Europe/Istanbul. Claim: entry `G1320`, 05:44.
- `pulled_at` basis: the entry's own time, 05:47 +03.
- One entry covers two cards. The desk's own queue names two return paths, `returns/1ns-403-r2/` and `returns/1ns-404/`, so
  the entry is filed verbatim at both and is not split or edited here. This card's line is the one beginning `1ns-404:`.
- What the line says: `packets/dia-20261219-0540/1ns-404` at `f434ec26`, 02:45:18 to 02:45:28 UTC, exit 0, 10/10, covering
  foreign session, non-finite clock, no onscreen cue, a real zero and later starts, out-of-span behavior and selected legacy
  answers. The card's `expect:` said `n=10` and the lane measured 10.
- The kill stands and this filing does not touch it: `docs/feed/specs/1ns-404/KILLED.md` records that the card is dead on the
  consumer measurement (no reader for `subStart` or `subStartOutcome`), not on a missing run, and the packet is kept as the
  artifact to re-cut from. So this card's packet rows carry no `deleted_at`.
- Owed by the desk: the `G1321` return receipt for this card.
