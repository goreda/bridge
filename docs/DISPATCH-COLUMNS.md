# DISPATCH.tsv columns

The ledger is read by gates, by the desk and by two labs. A cell that holds free text cannot be filtered: nobody
can say in advance what will come out of it, and twice on 2026-12-25 something did come out of one - a private
return note, a seat's internal detail, an application quote, a shortened digest, a peer timestamp.

## `status` is a closed vocabulary

The `status` cell takes exactly one of these fifteen words. Each is a distinct state and none substitutes for
another: `unlanded` and `returned` are not the same thing - one says the work is not in the tree, the other says it
came back - and both can be true at once, which is why `unlanded` is not folded into `returned`.

    landed        the work is in the target tree and an authorized check backs it (`landing_verified=yes` when
                  the landing is visible in this repository, `recorded` when the record lives in the product
                  repository and is named in tools/landed-no-landing-ref-debt.txt)
    absent-at-tip the defect is measured ABSENT at the tip and no landing is claimed: the row carries the
                  reading (tree, date, file:line) and `landing_verified` stays `unmeasured`. Weaker than
                  `landed` on purpose - it is an observation, not a landing, and it must not be used where the
                  card's own change is demonstrably in the tree (that is `landed` with yes or recorded)
    not-landed    the work is not in the target tree
    returned      a return came back and it has not been landed (`landing_verified=no`)
    unlanded      the work is not in the tree, said without saying it came back
    held          waiting on a decision from a seat or the owner
    refused       a gate or a reviewer refused it, with the cause in the unpublished record
    blocked       waiting on an external decision or an external party
    parked        set aside on purpose
    cleared       cleared for delivery; delivery state is not a landing state
    unrecorded    nothing has been said about this row yet
    withdrawn     the card was withdrawn; `dropped ...` and the former `closed` map here
    superseded    another row carries this card now, and this row says which
    not-a-card    it never was a card (`not-a-card-directory ...` maps here)
    retired       retired (`retired: ...` maps here)

Mapping applied on 2026-12-25, in one pass, with the counts it touched:

    withdrawn (65)            -> withdrawn
    superseded by the row ... -> superseded
    not-a-card[-directory]    -> not-a-card
    retired: ...              -> retired
    invalid-packet: ...       -> unrecorded
    returned-unlanded ...     -> returned, with landing_verified=no carrying the `unlanded` half
    dropped ...               -> withdrawn
    closed                    -> withdrawn   (34 cells; `closed` was this desk's own word, never in the list)

Anything else is a finding. `tools/check-dispatch-verdict.py` fails on a value outside this set.

`landed` requires `landing_verified=yes`; `returned` requires `landing_verified=no`. Both
`check-dispatch-verdict.py` and `check-returned-landing.py` read those two fields, so the two gates cannot ask
different questions about one row. Filling `landing_commit` back in to satisfy the old question would reopen what
emptying that column closed.

## `landing_commit` is not published; `landing_verified` is

A product commit id is not published in this table. middots and gorav are private repositories, so a sha is no
use to a reader without access: publishing it verifies nothing and leaks something. The sha lives in the
unpublished record, and the published cell carries only whether an authorized check backed the claim:

    landing_verified=yes        the commit was resolved in the product repository and it backs the landing
    landing_verified=no         the commit does not resolve there, or does not back the claim
    landing_verified=not-asked  no check was made

`landing_commit` is empty in every row, and a value there is a finding (`LANDING_SHA_PUBLISHED`).
`packet_commit` and `superseded_packet_commit` DO carry Bridge pins and are expected to: they say which packet a
card was measured against, and the Bridge is public. The gate looks at the field, not at the string.

## Where the sentences go

Free text does not disappear; it moves. A row that needs to explain itself writes that explanation in the return
record or the packet, and the ledger carries the verdict plus the pin. The ledger is published; the explanation
is not.

## The baseline

The rows written before this contract existed carry free text and are listed in
`tools/dispatch-verdict-baseline.txt`. The list may only shrink: a row that has been given a verdict leaves it,
and a row that reappears with free text after having had a verdict is a finding. A baseline that stays larger
than the tree's need is itself a finding, which is why the gate prints both counts.

## `acceptance` says what is owed, and by whom

`status` says where the card ended up; `acceptance` says what still has to happen for it to count. The two are
separate on purpose, and the acceptance cell is the one that goes stale: on 2026-12-27, 41 rows whose status was
already closed (superseded, retired, withdrawn, parked, void) still said they were waiting for a landing, and 146 rows
said they were waiting when nobody on this desk could ever measure them. A queue nobody can chase reads as work; it is
a measurement gap.

    unrecorded            nothing has been said about acceptance (the value most closed rows carry)
    accepted-pending-landing  a return was accepted and the landing is owed; someone can still land it
    accepted              same, older spelling
    derived-not-verified  the acceptance was derived from a reading and not verified by a run
    landed                the change is in the product tree and the row carries its landing record
    unmeasured            the acceptance question was asked and no measurement exists
    unmeasurable-here     the acceptance question cannot be answered from this desk: it needs one file:line from the
                          product tree, which does not resolve here. Counted and printed by check-landed-claims as
                          `unmeasurable_here`; it is a gap in the desk's reach, not a debt of the desk's
    unjudgeable           the question cannot be asked at all: the card pins no product path or file:line, so there is
                          nothing to look for. Enters no total - not accepted, not landed, not pending
    nothing-to-land       the card was accepted and there is no change to land: it is a measurement card. Counted and
                          printed apart from the pending queue, because a measurement card can never land and keeping
                          it in the queue makes the queue say something untrue
    no-ledger             the card rests on a record that exists in no tree today: nothing to measure, and nothing a
                          landing could restore. Not a landing debt and not unmeasurable - the record itself was never
                          produced or was never committed
    stale-pin             the card's claim was true when it was cut and the byte it pinned has changed since: it is
                          measurable, but what is measured is no longer what the card says. Not a defect and not a
                          landing debt - a pin that has to be re-cut against today or retired
    pending-measurement   the claim is countable, but not from this desk: the lane that holds the tree measures it. The
                          row names the target file and line. Not a landing debt and not `unmeasurable-here` - that one
                          is for a claim nothing anywhere can answer

A row may not sit in `accepted-pending-landing` unless someone can still land it. When the answer is "only the product
tree can say", the cell says `unmeasurable-here`, and when the card never said where to look it says `unjudgeable`.

## `landing_verified` says where the proof is, not how sure we are

    yes        the landing is visible in THIS repository: the card's clearance ref resolves here
    recorded   there is a record elsewhere (the product repository) and the debt file
               tools/landed-no-landing-ref-debt.txt names it for this card
    witnessed  there is no record to point at: a named lane measured the landing at a named time, and the row carries
               the witness and the date in verdict_source and verified_at. Weaker than `recorded` on purpose - the
               count is printed apart from the landed count so the number of landings that rest on someone's word
               stays visible
    unmeasured no record at all; this is a counted state, not a finding

`landing_commit` stays empty in every row: the published table never carries a product commit id.

## What a public row may name

A public row may name the packet pin, the lab, the target tree and the state. A base sha, a file sha256 and a product
path belong to the private assignment and to CLEARANCE's own note. A status cell says "private send carried with the
assignment" and nothing a reader could resolve against the private side. (Desk rules revision 38, 2026-12-25 04:02.)

This is the boundary the verdict cells are written to: a witness names the lane, the time and the numbers, and the path
and line live on the private record. The rule applies to rows written from 2026-12-27 on; the rows before it keep the
text they were written with, because the past is not rewritten.
