# implement-middots-fetch-calls-carry-their-deadline

Project: middots. Kind: change. Independent reviewer: in2. Product implementation belongs to the project lane.

## Claim and evidence

Two network request paths in the target file have no deadline of their own. One reads the transcribe counters on mount;
the other is a pre-check inside a retry loop. Neither carries a signal and neither carries a timeout, so a request that
never answers never rejects - and the guard each of them does have, a rejection handler, is never reached. The mount
chain waits with nothing to stop it; the loop waits at its own await, so its retry budget never gets to run.

Measured in this file: it holds three call sites of the same request function and no abort machinery at all. Only two of
the three are this card's, and the number that matters was corrected by the measurement rather than by a reading: the
first count said three, the measurement said two. The third path is out of scope because its caller already bounds it
with a controller and a ten-second abort, so that request arrives with a signal which is not this file's to set. That
distinction is the card's own lesson: a number is corrected by what was measured, not by what was counted first.

The target is the middots product file; its sha, size and ref travel on the private channel. It is named there by file
sha plus byte size, never by a line number alone: a line moves, a sha does not. The target row is `files/target.tsv`.
The bridge cannot verify it, because the product tree is not in this repository; the receiving seat verifies it there.
The base bytes travel with this card on the private channel and this packet does not carry them.

Base: unreproducible for recipients (private coordinates withheld)

base: private - this card's coordinates travel on the private channel, so rule 35's three lines cannot be read against a
snapshot here and the desk records that as NOT_RUN rather than as a pass.

## Requested change

- Give each of the two paths a deadline of its own, so a request that does not answer ends the way a refused one does.
- The counters read must end the mount chain the way it already ends on a network error; the pre-check must end the loop
  the way it already ends on a failed check.
- The caller must be able to tell a request that was cut from a request that was refused.
- Nothing else about either chain changes: the same calls, in the same order, with the same words on screen. Do not touch
  the third path or the module that already bounds it.

## Product acceptance (NOT_RUN)

For each of the two paths, all three, or the card is not closed: (1) is there a deadline, and what is it; (2) what happens
when it is exceeded; (3) what the caller sees when the request it made is the one that was cut.

The test must show the request was actually interrupted - the controller's own aborted signal, or the request rejecting as
an abort - and not merely that a timeout value was written somewhere. A written timeout is not evidence that a request
stopped.

Control: with the deadline removed from either path, that path's run goes back to waiting and its assertion fails.

Nothing was applied, no post-image equality was measured, and nothing was run in a browser.

**Deliverable.** One patch, against the base bytes the private assignment names, carrying the acceptance above and
exactly one LEDGER row. The card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone; the lab delivers a patch against the base bytes the private assignment names, the acceptance tests above, and one LEDGER row.
