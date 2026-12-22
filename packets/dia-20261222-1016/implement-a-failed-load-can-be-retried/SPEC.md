# implement-a-failed-load-can-be-retried

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle and `git apply --check` runs on them)

This packet carries no diff and no line of the file it is cut against. The base material, the desk's patch, the eight arms and the witness travel in one separate bundle on the private channel. `bash run.sh` reads this SPEC, the eight captures and the checker, and needs neither the bundle nor that tree.

**Which card this follows.** The earlier card on this surface asks what a failed load *says*. This card asks what a failed load *leaves behind*: the attempt it kept, and what the next call does with it. The two are separate: naming the failure changes what the caller is told, and clearing the attempt changes whether the caller can ask again.

**The behaviour, in words.** The load entry keeps the attempt it started, and the catch marks the library ready and answers the caller without clearing it. A second call therefore joins the attempt that already failed, and the module cannot ask again inside the same page. The attempt's identity is its own: it names one attempt, and the calls that joined it are the only rows that may repeat it.

## What the change must do

1. A failed load clears the attempt it kept, so the call after a failure starts a new one.
2. A call made while a load is still in flight joins that attempt instead of starting another; a load that answered keeps its attempt.
3. A failed load answers `failed` and is not announced as readiness; a load that answered hands the caller the library and answers `loaded`.
4. An attempt id names one attempt. The only rows that repeat an id are the calls that joined the in-flight attempt it belongs to.

The card does not cover the read above the load path, the failure's own name (the earlier card on this surface), or any retry policy on the caller's side: a second attempt is allowed, and how often it is made is not this card's subject.

## Acceptance

The packet carries a synthetic capture of the load path: `EVIDENCE rows=<n>` and one `CALL` line per call, carrying the fetch's answer, the attempt the call started or joined, the memo before and after the call, what the caller was told, and whether the call started an attempt of its own or joined one. `files/check.py` reads the contract from those lines and prints one `CHECK` line per rule; `files/arms.tsv` says which rule each of the eight arms breaks, and `arm8` empties the capture and has to leave the whole checker red. A capture that carries no failed load, no answered load or no in-flight load cannot measure the rules that need it, and the checker says so instead of reading green on the rules the capture did not have to test.

The change lands as one patch against the base bytes this card names, with the in-module witness green on the lab's own toolchain and one LEDGER row recording the behaviour.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names with its in-module witness green and one LEDGER row.
