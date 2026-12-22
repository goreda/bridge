# implement-a-budget-refusal-is-its-own-answer

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle and `git apply --check` runs on them)

This packet carries no diff and no code from that file. The base material, the desk's patch, the five arms and the witness travel in one separate bundle on the private channel. `bash run.sh` reads this SPEC, the five captures and the checker, and needs neither the bundle nor that tree.

**The behaviour, in words.** A probe asks a server for one answer and reports what it read. A refusal the probe can classify - a dead server, a timeout, an unreadable refusal - is retried inside the probe's own budget. One refusal is deliberately not retried: the server's budget signal. Today that refusal reaches the caller with every fact unset, so the caller cannot tell a budget signal from an answer that simply was not ok.

## What the change must do

1. The budget signal is reported as its own named fact, so a caller can tell it from any other refusal.
2. The budget signal stays un-retried; the existing deliberate exclusion holds.
3. An unreadable refusal keeps being retried inside the same budget, and is not reported as the budget signal.

The card does not cover the probe's retry schedule, its deadline, the credential it carries or the caller's own wording.

## Acceptance

The packet carries a synthetic capture of the probe: `EVIDENCE rows=<n>` and one `CALL` line per call, carrying the status the server answered, what the probe reported, and whether it retried. `files/check.py` reads the contract from those lines and prints one `CHECK` line per rule; `files/arms.tsv` says which rule each of the five arms breaks, and `arm5` empties the capture and has to leave the whole checker red. A capture that carries no allowed call or no refusal cannot measure the rules that need it, and the checker says so instead of reading green on the rules the capture did not have to test.

The change lands as one patch against the base bytes this card names, with the in-module witness green on the lab's own toolchain and one LEDGER row recording the behaviour.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names with its in-module witness green and one LEDGER row.
