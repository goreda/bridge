# implement-integrity-kind-is-bound-to-the-route

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle and `git apply --check` runs on them)

This packet carries no diff and no line of the file it is cut against. The base material, the desk's patch, the five arms and the witness travel in one separate bundle on the private channel. `bash run.sh` reads this SPEC, the five captures and the checker, and needs neither the bundle nor that tree.

**The behaviour, in words.** The preparation seam takes a source along one of two routes. Each route produces its own integrity label for the bytes it prepared, and the seam's test accepts either label whichever route produced the result. A result that came along one route and reports the other route's label is therefore accepted as a preparation, and the label stops saying anything about how the bytes were checked.

## What the change must do

1. A preparation the seam accepted carries the label its own route produces, not the other route's.
2. A result whose label is not its own route's label is refused, and the refusal names the label it saw.
3. Both routes stay reachable: a change that narrows the seam to one route is not this card.

The card does not cover the route decision itself, the helper's own byte checking, the cache directory or the process runner. It also does not cover what a caller does with a refusal.

## Acceptance

The packet carries a synthetic capture of the seam: one `BIND` line saying which label each of the two routes produces, `EVIDENCE rows=<n>`, and one `CALL` line per call, carrying the route, the label the helper reported, the seam's answer and, when it refused, the label it saw. `files/check.py` reads the contract from those lines and prints one `CHECK` line per rule; `files/arms.tsv` says which rule each of the five arms breaks, and `arm5` empties the capture and has to leave the whole checker red. A capture that carries no accepted call, no refusal, or no row for one of the two routes cannot measure the rules that need it, and the checker says so instead of reading green on the rules the capture did not have to test.

The change lands as one patch against the base bytes this card names, with the in-module witness green on the lab's own toolchain and one LEDGER row recording the behaviour.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names with its in-module witness green and one LEDGER row.
