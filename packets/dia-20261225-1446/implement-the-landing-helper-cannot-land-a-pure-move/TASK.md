# implement-the-landing-helper-cannot-land-a-pure-move - its own witness says so, and the card that landed it said otherwise

Cut 2026-12-25 14:47 +03. A desk card: `tools/land-patch.sh` is bridge tooling, the card is worked on the bridge,
and it has no lab queue because it has no lab.

## The observable defect

`packets/dia-20261225-0801/implement-the-landing-helper-can-land-a-move` landed (its pin is in its own dispatch
row) with the claim that the helper can land a move. Its own `run.sh` exits 1 in its own fixture, on the tip:

```
CHECK an-addition-lands PASS rc=0  1 file changed, 1 insertion(+)
CHECK a-modification-lands PASS rc=0  1 file changed, 1 insertion(+)
CHECK a-deletion-lands PASS rc=0  1 file changed, 3 deletions(-)
CHECK a-pure-move-lands FAIL rc=2 moved=yes rename_in_commit=no ['land-patch: the patch carries no index lines, so the post-image cannot be verified. Refusing.']
CHECK a-move-alongside-an-edit-lands PASS rc=0 moved=yes ['PATCH-POSTIMAGE-OK 1 file(s) match their index lines']
CHECK a-move-lands-when-the-staged-side-cannot-see-the-rename FAIL rc=3 moved=yes ['STAT-MISMATCH expected=2 files +1 -0 actual=3 files +9 -8']
CHECK a-genuine-mismatch-is-still-refused PASS rc=3 ['STAT-MISMATCH expected=1 files +1 -0 actual=2 files +2 -0']
RECEIPT implement-the-landing-helper-can-land-a-move checks=7 fail=2
```

Two of the seven checks are red and they are two different failures, not one twice: a pure move is refused at the
index-line step because a rename carries no index lines to verify the post-image against, and a move whose staged
side cannot see the rename is refused at the statistic step with a count that does not match.

The card that landed says `checks=7 with 2 red by design`. **Red by design is a claim about the helper's limits, and
it is only honest if the card's own text says the helper cannot do the thing its slug says it can.** That is the
defect this card is about: the slug and the commit subject both say "can land a move", the witness says it cannot,
and the receipt counts the reds without saying which claim they refute.

## The change

Make the two red checks pass, or narrow the claim to what the helper does and make the card's slug, its SPEC and its
receipt say that. Either is acceptable; what is not acceptable is a landed card whose own fixture is red and whose
title says green.

If the fix is code: a pure move needs the post-image verified against the tree rather than against index lines the
patch does not carry, and the staged-side case needs the statistic step to count the rename once instead of twice.

## Acceptance

Green means `run.sh` exits 0 with `checks=7 fail=0`, or the card's claim is narrowed and the receipt says which
check is a known limit with the reason written beside it. The desk will run `bash run.sh` in the packet and read the
receipt, not the prose.

## NOT_RUN

- No lab: bridge tooling.
- The arm-colours sweep moved from red=928 to 929 when this packet landed. That number is a count of arms, not a
  measurement of this defect; the receipt above is the measurement.

## Return

A patch to `tools/land-patch.sh` or to the packet's own claim, the `run.sh` receipt before and after, and one row in
`docs/bridge/BRIDGE-LOG.md` that records which of the two reds was a code gap and which was a claim that was too
wide.
