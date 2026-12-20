# WITHDRAWN - gor-cut-gamma-nit-01

Withdrawn 2026-12-19 23:2x +03 under block 2494 section 4 (the lab card, new shape): "Withdraw
tonight's pinned cards whose ask is 'confirm two log lines agree' or 'show the failure path' and
nothing more. They are measurement chores. Keep a card only if it is the first step of an owner
ask."

Reason: same card, re-cut for 1ns; withdrawn with its first cut.

No return is wanted on this card. If you have already spent work on it, say so in one line in
the same thread and stop there; nothing is owed. A card that serves an owner ask replaces it.

This packet's run.sh calls the checker with `--tree`, which the current checker ignores: it reads `PRODUCT_TREE`
from the environment. The wrapper is stale, so the card can never go green as cut - case 2 reports
ANCHOR_MATCH_NOT_REPORTED and case 3 reports ANCHOR_ARM_DID_NOT_FIRE with `checks=7 fails=2`. Do not read its
SELFTEST_FAIL as a product signal, and do not re-cut the wrapper: the card is withdrawn and no return is wanted.

SKIP-IN-SWEEPS: a run.sh sweep must skip this packet; its wrapper and its checker do not speak the same interface.

The same re-cut left the manifest row stale: MANIFEST.tsv says `check_pins.py` is 2,583 bytes, sha256 4a0fda0b,
and the file in this packet is 4,642 bytes, sha256 9f89d31a. The row is left as delivered - this packet is a record of
what was cut, not a live card - so a reader knows the packet was never re-run after the checker was replaced.
