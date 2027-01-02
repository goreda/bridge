# DISPATCH.tsv columns

<!-- BEGIN GENERATED COLUMNS - written by tools/dispatch-columns.py, never by hand -->

| # | column |
| --- | --- |
| 1 | `card` |
| 2 | `lab` |
| 3 | `dispatched_at` |
| 4 | `packet_commit` |
| 5 | `superseded_packet_commit` |
| 6 | `status` |
| 7 | `verdict_source` |
| 8 | `return_kind` |
| 9 | `integrator` |
| 10 | `target_tree` |
| 11 | `landing_commit` |
| 12 | `landing_verified` |
| 13 | `verified_at` |
| 14 | `arms_present` |
| 15 | `pin_update` |
| 16 | `cleared_by` |
| 17 | `cleared_at` |
| 18 | `clearance` |
| 19 | `file_owner` |
| 20 | `card_file` |
| 21 | `acceptance` |
| 22 | `not_run` |
| 23 | `baseline` |
| 24 | `pin_tree` |
| 25 | `writer` |
| 26 | `returned_at` |
| 27 | `build` |
| 28 | `landing_repo` |
| 29 | `landing_ref` |
| 30 | `landing_state` |
| 31 | `name_match` |
| 32 | `landing_evidence` |
| 33 | `accepted_at` |

33 columns, numbered from the header row of `docs/DISPATCH.tsv`. The row that appended a column appends its row here in the same commit; `tools/dispatch-columns.py --check` is what makes that true.
<!-- END GENERATED COLUMNS -->

## `docs/DISPATCH.tsv` is edited line by line, never through a csv round-trip

A csv writer re-quotes cells on the way out, so a script that reads the file, changes fifteen cells and writes it back
changes rows nobody touched: measured 2026-12-31, three rows came back with their quotes doubled while fifteen cells were
being edited. The edit that is meant to touch one column touches that column: read the line, split on tab, replace the
cell, join on tab. A tool that wants to prove it touched only what it meant compares the diff's line count to the number
of cells it changed.



The ledger is read by gates, by the desk and by two labs. A cell that holds free text cannot be filtered: nobody
can say in advance what will come out of it, and twice on 2026-12-25 something did come out of one - a private
return note, a seat's internal detail, an application quote, a shortened digest, a peer timestamp.

## `status` is a closed vocabulary

The `status` cell takes exactly one of the words below. Each is a distinct state and none substitutes for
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
    declined-at-base
                  a lab took the card and declined it on the pinned base, with a measurement: the claimed defect is
                  not there. Not `refused` (a gate or reviewer), not `not-landed` (work outstanding when the work was
                  shown not to be needed), not `withdrawn` (nobody withdrew it)
    pushed-unbuilt
                  the work is in the target tree and its landing is witnessed, and no build verdict exists for its
                  bytes. Not `landed`, because `landed` must not be readable as "it works"; not `unlanded`, because
                  the work is there. It owes a build, so it is open work
    invalid-packet
                  the packet was dispatched and never became runnable: it names no landing target, no return record
                  and no landing record exist, and its own arms verdict is red for want of a `run.sh`. Not `refused`
                  (no gate or reviewer refused it - its own test is red) and not `not-a-card` (a packet existed and
                  did not pass). Restored 2026-12-29 (main) after the 2026-12-25 mapping below folded it into
                  `unrecorded`, which said nothing had been measured about a row where something had
    returned-bytes-lost-after-delivery
                  a return arrived, was verified, and its bytes survive nowhere: the return is unverifiable rather
                  than open. A state of the return, not a reason attached to a retirement

Mapping applied on 2026-12-25, in one pass, with the counts it touched:

    withdrawn (65)            -> withdrawn
    superseded by the row ... -> superseded
    not-a-card[-directory]    -> not-a-card
    retired: ...              -> retired
    invalid-packet: ...       -> unrecorded   (reversed 2026-12-29: 46 rows carried a measured state and the
                                                mapping made them read as rows nobody had looked at; they carry
                                                `invalid-packet` again, and the word is in the list above)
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

## `pin_tree`: which tree a pin resolves in

A pin is bare forty hex. Until 2026-12-29 nothing on the row said which repository that commit belongs to, and no
seat could answer for all of them: the same rows measured `unexplained=615` in a clone with forty refs and 54 in a
clone that had fetched more objects, because a pin from another repository is simply absent here. `pin_tree` names
the tree per row. Column 24 - the ledger's last two cells are `pin_tree` (24) and `writer` (25), and every gate reads
them by the header's own name rather than by position, so a row written before either column existed answers nothing
instead of answering `-`.

Three values, and no blank:

- `goreda/bridge` - the pins on this row resolve in the Bridge. The gate looks for them in this object set, and a
  missing one is a finding.
- `goreda/gor`, `goreda/gorav` (or another repository name) - the pins belong there. The gate does NOT look for them
  here and does not count their absence as debt; resolving them is that repository's seat.
- `unrecorded` - the row never recorded a tree. Its unresolved pins are counted as "does not resolve here", never as
  debt, and are never guessed into a repository.

Rows written before the column existed carry `unrecorded`: 424 rows whose pins were measured in the Bridge object set
carry `goreda/bridge`, and 640 carry `unrecorded` (555 with no pin resolvable here, 59 mixed, 26 with no pin at all).
A new row that leaves the cell blank is a defect the gate names, because a blank would read as "no tree needed".

## `writer`: the seat that writes the change (2026-12-30)

Column 25. `writer` names the seat that writes the change a card asks for - not the lab that returned the verdict, and not
the integrator that lands it. An accepted row names all three, and the cell is required for a row whose `status` or
`acceptance` is an accepted state and whose `dispatched_at` is on or after 2026-12-28. Rows written before carry no
twenty-fifth cell: a short row answers nothing rather than answering `-`. `tools/check-accepted-has-a-writer.py` enforces
it and `docs/bridge/DISPATCH-COLUMNS.md` carries the role's full account. It exists because on 2026-12-28 thirty-two rows
said "accepted" and not one of their packets held a patch: the role that writes the change had no name in the ledger, so
nothing was written and the rows read as a queue.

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
    pending-measurement   the claim is countable, but not from this desk: the lane that holds the tree measures it.
    cannot-land-here      the change cannot be landed from any tree this desk can reach, and the row says why in its
                          own cell: the returned patch does not apply to a buildable tree, or the leg it touches
                          cannot be built off the owner's machine. Not `pending-measurement` (which says a lane will
                          measure it) and not `unmeasurable-here` (which is about one file:line): it waits on a
                          DECISION about a tree that is out of this desk's reach. Counted every run, so it cannot age
                          into a queue by nobody mentioning it The
                          row names the target file and line. Not a landing debt and not `unmeasurable-here` - that one
                          is for a claim nothing anywhere can answer

A row may not sit in `accepted-pending-landing` unless someone can still land it. When the answer is "only the product
tree can say", the cell says `unmeasurable-here`, and when the card never said where to look it says `unjudgeable`.

## `not_run` counts the legs the card says cannot run (2026-12-29)

`not_run` is the number of acceptance legs the card itself states cannot be run where the work is measured, with the reason living in the card body; a card that states none carries `0`, and a number without that sentence in the card is a count of nothing.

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

## `landed` says where the work is, not that it compiles (2026-12-28)

Three days of pushes carried `nothing was typechecked`. On 2026-12-28 the delivery branch failed to compile, and that
was the first real compiler verdict in three days: every row written before it that says `landed` had never been asked
whether its bytes compile. The word was not a lie - it says where the work ended up - but it was a gap, and a gap a
reader fills with "it works".

From **2026-12-28T19:00:00+03:00** a row may be written `landed` only when a build verdict exists for its bytes at the
named tree:

    built       a compiler ran on the landed bytes and returned 0; for a gate row, its own test suite returned 0
    recorded    a build verdict was measured on another lane and is named (the same shape as landing_verified=recorded)
    built-red   it ran and failed. A row whose bytes do not compile may not say `landed`, at any date.

A row whose work is in the tree with its landing witnessed and no build verdict is `pushed-unbuilt`: a state of its
own, so nobody reads `landed` as "it works", and open work, because it owes a build.

The eleven rows that already said `landed` keep their word. A status is a claim about where the work ended up, written
when it was written; rewriting eleven rows across five gates in one pass would change counts nobody has re-measured.
Instead every row that says `landed` has a line in `docs/LANDED-UNBUILT-<date>.tsv` carrying its build state -
`not-asked` where no compiler has seen it - and `docs/LANDED-MARKERS-<date>.tsv` carrying the file and the marker that
would not be there if the landing had not happened. `tools/check-landed-built.py` prints the split and refuses a row
with neither:

    LANDED_MARKERS named=11 private_record=0 rows=11
    LANDED_BUILT landed_rows=11 built=2 built_red=0 recorded=0 not_asked=9

`not-asked` is a count, not a pass, and `built` without a `membership` cell is refused: a target compiling is a compile
verdict for every file in it only when the target has no `exclude:` and no `sources:` filter.

A word joins this vocabulary when the desk needs to COUNT it, not when it needs to DESCRIBE it. `declined-at-base` and
`pushed-unbuilt` are counted every night and join. A one-off event keeps its own sentence in the row and does not
become a word unless the desk will total it.

## Shared columns: their declared shape

<!-- written by hand, 2027-01-01; the machine-readable form is docs/DISPATCH-COLUMN-SHAPES.tsv and
     tools/check-column-shapes.py holds every row to it. This section is the prose a reader needs;
     the TSV is what the gate reads. -->

Eleven columns are read by eleven or more scripts (`docs/CELL-READERS.tsv`). A column read by that
many gates is not a cell, it is a contract: its shape is declared once, in
`docs/DISPATCH-COLUMN-SHAPES.tsv`, and one test holds every row to it. A word joins a vocabulary
only by editing that file, which is the point - a word that arrives by being typed is a word nobody
declared.

| column | what it means | legal shape | written by |
| --- | --- | --- | --- |
| `card` | the card or row id; a file name appears where the row was opened from a file | letters, digits, `. _ + -`, no leading punctuation | the seat that opens the row |
| `status` | where the row is in its life | the 21-word vocabulary in the spec | desk |
| `packet_commit` | the commit that carries the packet | 7-40 hex, or empty; 15 rows that carried prose at the base commit keep it (named, counted, never written again) | croupier |
| `dispatched_at` | when the request left the desk | ISO 8601 with `+HH:MM`; 280 rows that were like that at the base commit keep it (279 write the offset without a colon, 1 is a bare date) | desk |
| `integrator` | who lands it | free text, no tabs | desk |
| `landing_commit` | the commit the work landed in | 7-40 hex, or empty | croupier |
| `target_tree` | which tree the work lands in | `gorav`, `middots`, `gor`, `bridge`, `instinct`, `kni`, or `goreda/<tree> [main]` | desk |
| `verdict_source` | what the verdict rests on: a named measurement, not a word | free text, no tabs | desk |
| `acceptance` | the row's acceptance state | the 14-word vocabulary in the spec | desk |
| `landing_verified` | whether the landing was verified, and how | `unmeasured`, `resolved`, `witnessed`, `yes`, `no`, `recorded`, or empty; `resolved` means the commit exists and main carries it, and `landing_ref` names the ref | desk, or `land-from-product.py` |
| `lab` | which lab or seat the request went to | letters, digits, spaces, `.+()-` | desk |

The test is red when a row breaks a declared shape, and it counts legacy values apart instead of
failing them.

Legacy means *this row was like that at the base commit*, not *this shape exists*. The base is
`9f1d0eee2`; `docs/DISPATCH-COLUMN-LEGACY.tsv` names each legacy cell by the sha256 of the row line
it sat on, and the test allows a legacy value only where that exact row carried it then. A row
written after the base may only use the declared shape: write `+HH:MM`, not `+HHMM`, and write the
commit, not `packet=<hex> unnamed`. A shape-keyed exemption would let a new row wear the exemption,
raise the legacy counter and leave every gate green, which is a bypass with a receipt.

The base is a commit, so a legacy row that is edited stops being legacy: its line changes, its
sha256 no longer matches, and its old value is red until the row is rewritten in the declared shape.
That is the intent - a row you touch is a row you bring up to the contract.

A hand edit is still an edit: two hand changes to `docs/DISPATCH.tsv` (the `landing_repo` form and moving the
landing sha to the private record) changed 21 rows without carrying their bindings, and the gate went red on all 21
with nothing wrong in the values. The gate was right; the edit was the fault. `tools/repair-legacy-bindings.py`
repairs that class: it asks the gate's own question (which rows carry a legacy value with no binding), pairs each
with an orphaned binding on (column, value), and moves it. The value has to be equal to pair, so a repair cannot
change one, and the baseline is never re-seeded - 295 entries before, 295 after. Any future hand edit either carries
its binding or runs this tool; the two columns that moved by hand now go through a tool as well.

Editing a legacy row brings it up to the contract; when a tool does the editing, the tool does the
normalizing, and the gate is not loosened. Three writers rewrite ledger rows in place -
`tools/sync-clearance-column.py`, `tools/write-landing-row.py`, `tools/return-to-custody.py` - and
all three aim at rows that carry legacy cells: of the 295 legacy rows, 292 still have no
`returned_at`, all 295 have no `landing_commit`, and 205 are in the clearance writer's live set.
Measured before the fix: one landing write on a legacy row turned the column gate red for a reason
that had nothing to do with the landing, which is how a gate stops being read. So each writer calls
`clearance_state.carry_legacy` as it moves a row, which either normalizes the legacy value into the
declared shape or, when the value cannot be normalized without inventing one, moves that row's
binding to the new line. A binding is moved, never created, so the count can fall and cannot grow.
Measured after: the clearance sync normalizes 8 cells and stays green; a landing on a `+HHMM` row
normalizes and stays green; a landing on the bare-date row carries its binding and stays green.

## How a landing gets into the ledger

`landing_commit` used to be written by hand, and the hand stopped: 19 cards the croupier found in origin still read
`accepted-pending-landing`, because `docs/review/CARD-LANDINGS.tsv` stopped on 2026-12-12 and nothing carried a
product commit back into `docs/DISPATCH.tsv`. The reader was not blind; the bridge never made the measurement.

`tools/land-from-product.py` makes it. For every open row with no `landing_commit` it searches each product clone
named on its command line for a commit whose subject names the card, and writes what resolves, in three states:

| state | what it means | counts as |
| --- | --- | --- |
| `landed-main` | the commit exists and `origin/main` (or `master`) carries it | landed |
| `landed-branch` | the commit exists and only a lane or delivery branch carries it | open |
| (empty) | no commit names the card | open |

The state is written to `landing_state`, the repo to `landing_repo`, and `landing_ref` always names the ref the
answer was measured at - a `resolves` that does not name its ref cannot tell "this commit does not exist" from
"this commit is not on main". `landing_verified` is `resolved`: the only thing measured is that the commit exists
and main carries it, which is not a run. A sha that does not resolve, or that only a local branch holds, is never
written. The same scan regenerates `docs/review/CARD-LANDINGS.tsv`, so the snapshot and the ledger cannot disagree.

It runs per round, not on a bridge push: the thing that makes a landing is a push to a product repo, and the
bridge never sees that push.

The `normalize` column of the spec says how each legacy shape is brought up: `+HHMM` gains its
colon, `packet=<hex> unnamed` becomes the commit the column means. Two values have no lossless form -
the bare date and the `no-packet:` prose - so those two rows keep their binding until a person writes
them, and no tool invents a time or a commit for them. Re-basing the legacy
baseline is an explicit act: regenerate the file at a new commit and say so in the row's `verdict_source`.

## Boundary cases the product-source gate counts as PRODUCT_SOURCE, and why that count is right

Two findings in `tools/no-product-source-debt.tsv` sit at the edge: they are not copies of a product file, and they
are not excused either. The debt list is content-addressed, so the record of why lives here rather than as an
allow-list row - an allow-list row would turn a content decision into a path rule and would keep excusing the path
after the bytes changed (main, 2027-01-01).

| path | sha256 at 2027-01-01 | why it is counted, and why it stays |
| --- | --- | --- |
| `returns/in2-3/refgen.py` | `9090ac448e296c8eef7340dd614fcf0e529fa5fdb04e0f675add5224818006f6` | an independent reference implementation of a public algorithm (ST 2084 PQ / mask array), written to measure the product, not a copy of product source; the gate counts it as PRODUCT_SOURCE and that count is correct - the record is the reason, not an exemption |
| `returns/in2-P2/refgen.py` | `63c10c67eda78f931ce15185d61baa7338585e88fa3a498526617664ccbdaa2f` | an independent reference implementation of a public algorithm (ST 2084 PQ / mask array), written to measure the product, not a copy of product source; the gate counts it as PRODUCT_SOURCE and that count is correct - the record is the reason, not an exemption |

The file bytes are not touched to carry this note: a one-line comment in either file changes its sha256, and a debt
row whose digest moves is a new finding, not a covered one.
