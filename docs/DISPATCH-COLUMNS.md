# DISPATCH.tsv columns

The ledger is read by gates, by the desk and by two labs. A cell that holds free text cannot be filtered: nobody
can say in advance what will come out of it, and twice on 2026-12-25 something did come out of one - a private
return note, a seat's internal detail, an application quote, a shortened digest, a peer timestamp.

## `status` is a closed vocabulary

The `status` cell takes exactly one of these words:

    landed        the work is in the target tree, and `landing_commit` names the commit that carries it
    not-landed    the work is not in the target tree, or `landing_commit` is empty and the claim is unsupported
    returned      a return came back and it has not been landed
    blocked       waiting on an external decision or an external party
    parked        set aside on purpose, with the reason in the unpublished column
    cleared       cleared for delivery; delivery state is not a landing state
    unrecorded    nothing has been said about this row yet

Anything else is a finding. `tools/check-dispatch-verdict.py` fails on a value outside this set.

`landed` requires `landing_commit`: a filled cell that resolves in the target tree. The verdict is read from the
column, not from the sentence - a row that says "landed 3635a20 per the tree map" while the column is empty is
`not-landed`, because the column is the record and the sentence is a claim.

## Where the sentences go

Free text does not disappear; it moves. A row that needs to explain itself writes that explanation in the return
record or the packet, and the ledger carries the verdict plus the pin. The ledger is published; the explanation
is not.

## The baseline

The rows written before this contract existed carry free text and are listed in
`tools/dispatch-verdict-baseline.txt`. The list may only shrink: a row that has been given a verdict leaves it,
and a row that reappears with free text after having had a verdict is a finding. A baseline that stays larger
than the tree's need is itself a finding, which is why the gate prints both counts.
