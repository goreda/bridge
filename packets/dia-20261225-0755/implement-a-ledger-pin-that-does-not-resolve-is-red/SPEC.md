# implement-a-ledger-pin-that-does-not-resolve-is-red

Kind: change. This card is the desk's own tree, so nothing about it is private: the ledger it guards, the gate it asks for
and the fixtures it measures are all in `goreda/bridge`.

Base: goreda/bridge 1c6ba8f3de9953f9c34f00f95b74763d590505b8

Integrator: the desk. Target tree: `goreda/bridge` main. A return is one patch, the acceptance run and one LEDGER row.

**What is being changed.** `docs/DISPATCH.tsv` carries a `packet_commit` cell and `docs/bridge/CLEARANCE.tsv` carries a
`cleared_ref` cell, and both are read as commits by every gate that compares them: a clearance is valid only for the ref it
names, and a row's pin is what the public-surface check resolves. Nothing in the tree checks that those values exist. On
2026-12-25 the row `implement-mail-family-guards-the-other-three-reads` carried the pin `439043a50b2e...` in its second pin
cell, and `git cat-file -t` answered `not our ref`: the ledger was pinning a commit the repository does not have, and the
gates were green. The public-surface gate caught the same class in its own column the same night, which is how the desk
learned its ledger had no such check at all: `unbound-pin=0` measured that every pin was *bound to a row*, never that the
pin *resolved*.

## The question this card answers

does every pin the ledger carries resolve to an object in this repository, and does a pin that does not resolve turn the
gate red with the row's name on it?

## Requirement

A gate reads the three pin columns of `docs/DISPATCH.tsv` (`packet_commit`, `superseded_packet_commit`) and `cleared_ref`
of `docs/bridge/CLEARANCE.tsv`, resolves each with `git cat-file -t`, and refuses - non-zero exit, one
`PIN_UNRESOLVED <file> <card> <pin>` line per value that does not resolve - while a ledger whose pins all resolve prints one
`DISPATCH_PINS_OK rows=<n> resolved=<n>` line and exits zero. A value that is present and is not 40 hex is named as
`PIN_MALFORMED`, not skipped, because a cell that cannot be a pin is the same defect in a different shape.

**The scope is part of the answer, and so is the object set.** The gate's own line names both, in these words:

> the three pin columns of `DISPATCH.tsv` and `cleared_ref` of `CLEARANCE.tsv`, resolved against the objects this clone
> holds after a full fetch; a value absent from origin's refs is reported as missing from the repository, not from the clone.

A gate that resolves pins in whatever its own clone happens to hold is measuring the clone, not the repository, and
`resolved` means nothing in a clone nobody fetched. So the gate prints the set it used, and a reader who has not fetched
knows which of the two answers they are reading.

## What the ledger measures today, at the cut

Measured at `aad4209c9`, after `git fetch origin '+refs/heads/*:refs/remotes/origin/*'` and `git fetch --tags`, with every
value checked by `git cat-file --batch-check`:

- `packet_commit` alone: 9 findings - 2 unresolved (`1ns-001c`, `implement-overlay-trace-real-rows-from-the-owner-diag`) and
  7 malformed (`in2-207`, `video-source-refusal-reasons`, four `review-*-test` rows, `implement-a-backend-refusal-keeps-its-code`).
- the three pin columns plus `cleared_ref`: 14 findings - 4 unresolved (the two above plus
  `implement-mail-family-guards-the-other-three-reads` and `implement-ass-packet-refusals-name-their-guard`, both in
  `superseded_packet_commit`) and 10 malformed (the seven above, `implement-a-discard-that-cannot-be-accepted-is-counted`, and
  two cells in `superseded_packet_commit` that hold a sentence rather than a pin).
- `CLEARANCE.tsv`: 0 unresolved.
- `git ls-remote origin` has no ref beginning with any of the four unresolved shas, which is why they are reported as missing
  from the repository and not as a stale clone.

The two numbers a reader has to keep apart: 9 is one column, 14 is three columns and the clearance file. A single count that
does not say which columns it read is not a count.

**Measured again on 2026-12-26 at `4bb60863d`**, by the same witness against the live ledger: `pins=1273 unresolved=614
malformed=1`. The figure moved because the ledger grew and because the count is taken against the objects this clone holds
after a fetch; the 14 above stays as the cut's measurement at `aad4209c9`, and neither number is the card's subject. The
premise is that no gate resolves pins at all, and that is still true at this revision.

## What the witness measures

`bash run.sh` runs `files/check.py`, which resolves the pins of three shipped fixture ledgers and then the live ledger:

1. a fixture whose pins all resolve is green, with no findings;
2. a fixture carrying one dangling pin is refused, and the finding names the row;
3. a fixture carrying a pin that resolves to a blob rather than a commit is refused, and the finding says which;
4. the live ledger is scanned and its counts are printed, whatever they are;
5. the gate exists at `tools/check-dispatch-pins.py`;
6. the gate refuses the dangling fixture with a non-zero exit and the row's name in its output.

Checks 5 and 6 are red at the cut, by design: the gate this card asks for does not exist yet, and the card's own witness
says so rather than passing on a gate that is not there. A return turns all six green.

## What this card does not test, and says so

Whether a pin that resolves is the *right* pin. A commit can exist and be the wrong one, and this gate cannot tell; the
clearance ref and the packet's own MANIFEST remain the checks for that. The gate also does not resolve pins that name a
branch or a tag rather than a sha, because the ledger's cells are shas by convention and a ref name in that cell is a
different defect with its own finding.

## What the packet carries

`files/check.py`, the three fixture ledgers under `files/fixtures/`, `files/arms.tsv`, `files/pins.tsv`,
`files/SECRET-SCAN.txt`.

Executable acceptance: `bash run.sh` inside the packet, and the patch this card asks for is `tools/check-dispatch-pins.py` plus one LEDGER row.
