# middots-main-sha-ref-binding

Project: middots. Kind: guard.

One claim: MAIN-SHA.txt names the lane's account.js digest and main's beside it, and the lane's blob recomputes to the value FILES.tsv carries: 4e26e159, with 2353d969 named as main's.

Acceptance: the desk runs run.sh and its output stands alone. Independent review: middots lab, read-only; a read-only review does not accept this card.

## The pin

- `MAIN-SHA.txt:10` - `account.js                       4e26e159ba70a724178302f70e4cfd362926d6cb   (main: 2353d969)`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `DIGESTS_OK 4e26e159 lane, 2353d969 main`, exit 0.
- Red: the claim moved in a copy that is green first -> `DIGESTS_FAIL`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

That main's account.js is still 2353d969 is not measured: the card checks the lane digest and that the two named digests differ.
