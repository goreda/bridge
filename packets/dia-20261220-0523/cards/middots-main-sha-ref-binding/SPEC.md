# middots-two-digests

Project: middots. Kind: guard.

One claim: The lane's account.js bytes recompute to the digest MAIN-SHA.txt prints for the lane, 4e26e159, and FILES.tsv carries the same value; the short digest 2353d969 is named as main's beside it. Main's bytes, the full ref and the file's origin are UNPROVEN.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `MAIN-SHA.txt:10` - `account.js                       4e26e159ba70a724178302f70e4cfd362926d6cb   (main: 2353d969)`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `DIGESTS_OK 4e26e159 lane, 2353d969 main`, exit 0.
- Red: the claim moved in a copy that is green first -> `DIGESTS_FAIL`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Main's account.js bytes are UNPROVEN: only the eight-character prefix 2353d969 is named, and the card does not read main's file. The full 40-character ref and the file's origin are not measured; what is measured is the lane's blob against the digest the tree prints for the lane and against FILES.tsv.
