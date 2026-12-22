# implement-a-released-token-is-not-a-duplicate-commit

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; the lab cuts against its own tree and no base bytes travel with this packet)

This packet carries no diff, no base bytes and no product identity. `bash run.sh` reads this SPEC, the five captures and the
checker, and needs nothing outside this directory.

**The behaviour, in words.** A token moves through three states: reserved, committed, released. Committing a token that is already committed answers a duplicate-token refusal. Committing a token that was already released answers the same duplicate-token refusal today, so "you already committed this" and "you already released this" arrive as one answer, and a caller cannot tell a second commit from a commit after a release.

## What the change must do

1. Committing a token that is already committed keeps its duplicate-token refusal.
2. Committing a token that was already released answers a refusal of its own, named for the release, so the two facts are told apart.
3. Releasing a token that is already released keeps its duplicate-token refusal; the released-token refusal belongs to the commit path alone.

The card does not cover reservation, the capacity arithmetic, the generation reset or the instance-id allocator. It also does not cover what a caller does with either refusal.

## Acceptance

The packet carries a synthetic capture of the ledger: `EVIDENCE rows=<n>` and one `CALL` line per call, carrying the state the token was in, the operation the caller asked for and the answer the ledger gave. `files/check.py` reads the contract from those lines and prints one `CHECK` line per rule; `files/arms.tsv` says which rule each of the five arms breaks, and `arm5` empties the capture and has to leave the whole checker red. A capture that carries no accepted call or no refusal cannot measure the rules that need it, and the checker says so instead of reading green on the rules the capture did not have to test.

The change lands as one patch in the lab's own tree, measured there: the lab's own tests exercise the three states and the two refusal names on its own toolchain, and the same rules are green on the lab's run, with one LEDGER row recording the behaviour.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands in the lab's own tree, its own tests exercise the three states and the two refusal names there, and one LEDGER row records the behaviour.
