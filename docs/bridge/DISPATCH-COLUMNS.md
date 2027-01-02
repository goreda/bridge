# The DISPATCH columns, and who owns a file

`docs/DISPATCH.tsv` has 25 columns. The twenty-fourth is `pin_tree`, added 2026-12-29, and the twenty-fifth is `writer`, added 2026-12-30. This paragraph said "18 columns, the last one is `file_owner`" until then, which had been true on 2026-12-25 and stopped being true on 2026-12-29; a count in a contract is a claim about the tree and goes stale like any other.

| column | name |
|---|---|
| 1 | card |
| 2 | lab |
| 3 | dispatched_at |
| 4 | packet_commit |
| 5 | superseded_packet_commit |
| 6 | status |
| 7 | verdict_source |
| 8 | return_kind |
| 9 | integrator |
| 10 | target_tree |
| 11 | landing_commit |
| 12 | verified_at |
| 13 | arms_present |
| 14 | pin_update |
| 15 | cleared_by |
| 16 | cleared_at |
| 17 | clearance |
| 19 | file_owner |
| 20 | card_file |
| 21 | acceptance |
| 22 | not_run |
| 23 | baseline |
| 24 | pin_tree |
| 25 | writer |

## The rule for `file_owner`

The seat that holds the card **and** the accounting file it writes. From the first new row onward it is required; a new
row with `-` where the card has an accounting file is a defect. Historical rows carry `-`: the owner was not recorded
when they were written, and a guessed owner is worse than a blank one.

One accounting file has one owner. `rig/swift-check/stubs-e/DECLARED-GAPS.txt` is the gor lane's. A seat that does not
own a file does not land a patch that writes it. The reason this column exists: on 2026-12-25 three seats wrote that one
file within twenty minutes and its count was whatever landed last - 1,619, then 1,647, then 1,649 - because the queue
said who held a card and never who owned the file.

## Column 5, and a card whose rows pin one commit

`superseded_packet_commit` names the pin that a row's cut replaced. A card whose rows all pin the same commit has no earlier
pin to name, so an empty column 5 there is the right answer and not a missing value. The defect a gate should look for is an
empty column 5 on a row whose card has an earlier cut at a *different* pin. Measured on 2026-12-25 on five cards - 1ns-320,
1ns-401-r2, 1ns-403-r2, in2-7, implement-a-failed-load-can-be-retried - where two rows carry one pin; a gate that flags those
five stays red forever, and a red that cannot go green stops being read.

One of those five carries a separate fact that is a record and not a defect to repair: 1ns-401-r2's earlier send pins
`212bd601`, while the card's 0544 cut is carried by `586ff331`, so the earlier send's own pin is not in the ledger. The send
happened; the ledger simply never held its pin. It is written down here rather than corrected, because a pin invented to fill
the gap would be a false record of a real dispatch.

## A row that points at another row names the packet path, not the pin

When one row's cell says another row superseded it, the sentence names the packet: `superseded by the row dispatched
2026-12-23T17:19:38 at packet packets/dia-20261223-1644/...`. A 40-character pin in a status cell is a product revision
written on a public surface, and the pre-push gate refuses it as `BARE_SHA_IN_RECORD`: on 2026-12-25 fourteen cells carried
one and the landing was stopped, correctly. The packet path says which card is meant, it is already public, and it resolves
for a reader who has the tree.

## A row pins the card's newest cut, and a retired row pins the cut it dispatched

The current row for a card carries the pin of that card's **newest** cut: a row that pins an older cut while a newer one
exists records the card's state as of an older moment. A retired row is the exception and keeps its own pin, because it
records the cut it actually dispatched; that is history, not staleness.

How to tell them apart, mechanically: list the card's directories under `packets/`, take the newest, and ask whether the
row's pin carries that directory (`git cat-file -e <pin>:<packet>/<the packet's spec>`, or its task file for a packet cut before
2026-12-18). Measured on 2026-12-25 over 1,050 rows: 980 pins carry the card's newest cut, 22 do not, and 48 have no pin
or no directory. Of the 22, every current row was already correct once the supersession rows were retired - the stale pins
sat on the retired rows, where they belong - and 11 pointed at a directory that carries no card file at all, which is the
next rule rather than a pin question.

## A row may only point at a directory that carries a card

`packets/<stamp>/<card>/` is a card directory only when it carries its spec or its task file. A row that points anywhere else
- a payload directory holding only `files/`, a bundle directory holding other directories, a stamp directory holding another
card, a directory of test files, or a directory holding a document that is not a card - is misclassified, and its state
describes something that was never a card.

Measured on 2026-12-25: eleven rows pointed at directories with no card file. They are marked `not-a-card-directory
(<reason>)` in the status cell and leave the dispatch queue; the rows are not deleted, because a row that was wrong once is
still the record of what was believed. The reasons are a closed set: `payload-only`, `bundle-dir`, `stamp-dir`,
`test-files`, `document-not-a-card`. A document under another name (a problem note, a readme, an assertion note) is not a
card, and treating one as a card invents a card that was never cut.

## A card cannot be cut without an integrator and a target tree

`integrator` and `target_tree` are not optional cells. A return whose integrator was never recorded is a return nobody
lands, and the place to refuse it is the cut, where the name can still be found - not the return, weeks later, when the lab
has done the work and the card sits in a queue with no owner.

`tools/check-cut-integrator.py` runs inside `docs/bridge/precut.sh`, so a cut whose card names neither cell does not leave
the desk. A blank means empty or `-`: a dash is not an answer.

Measured on 2026-12-25 over the whole ledger: 680 live rows are missing one of the two cells, and 8 `returned-unlanded`
rows are missing both. Of those 8, one card's own SPEC names its tree (kni) and the seat can be derived; seven name no tree
anywhere, and those are recorded as `no integrator was ever recorded` rather than filled with a guess.

## The two cells are written from a vocabulary, and `kni` joined it on 2026-12-25

`integrator` and `target_tree` are not free text. `target_tree` reads `gorav`, `middots`, `gor`, `bridge` or `instinct`, and
`integrator` names the seat that lands in that tree (`gorav-mimari`, `the middots seat`, `gor-lane`, `desk`). `kni` joins both
lists on 2026-12-25: `goreda/kni` is a project of its own and the card `kni-joiner-page-counters` says "Accountable: the kni
lane lead" in its own task file, so its row now reads `kni` / `kni-lane` and its grandfather entry is gone. Before this the value
existed only in the paragraph above, which named the tree in prose and left the row unfilled.

Adding a value to a vocabulary re-reads every row that uses the column, because a value that was unrecognised becomes a
recognised one. Measured after the edit: this row is the only one in the ledger that carries `kni`, and
`tools/check-return-route.py` moves from `missing=1 grandfathered=1` to `missing=0 grandfathered=0` while
`tools/check-landing-target.py` returns exactly what it returned before the edit (`landing_target_not_applicable=1 kind=report`,
`landing_target_desk_card_records=NOT_VISIBLE`, `LANDING_TARGET_OK`). No other row's reading changed. No gate was red because
of `kni` before this edit - what was red was the ledger, with a row sitting on an empty cell.

## A card names where it applies, or says its coordinates are private

`tools/check-card-product-path.py` runs in `docs/bridge/precut.sh`: a new packet's card text names at least one product
path (a path with a code extension, not counting the packet's own `files/...`), or it declares that its coordinates travel
privately. A private card must not name a path on a public surface, so the marker is the alternative and not a loophole:
either the desk can say where the change goes, or it has said, in the card, why it cannot.

Measured on 2026-12-25: of 112 `returned-unlanded` cards, 35 carried "the card names no product path and no commit message
names it". A card with nowhere to apply itself is a request to go looking, and the integrator pays for it.

## Column 25, `writer`: the seat that writes the change

This role was written here as column 24, before `pin_tree` existed. The twenty-fourth column is `pin_tree` now (`183bbec56`, 2026-12-29): the number moved and the role did not, which is why the table above and this heading had to be corrected together.

`writer` names the seat that writes the change a card asks for - not the lab that reviewed it, and not the seat that
lands it. The three roles are separate and an accepted row names all three: the lab returns a verdict, the writer turns
it into bytes, the integrator lands them. The cell is required for a row whose `acceptance` or `status` is an accepted
state and whose `dispatched_at` is on or after 2026-12-28. Rows written before carry no twenty-fifth cell; a short row
answers nothing rather than answering `-`, and `tools/check-accepted-has-a-writer.py` pads it instead of crashing on it.

The gate reads both cells that carry this vocabulary - `status` and `acceptance` - because a row is accepted if either of
them says so, and reading one of the two is how a row goes unjudged.

Why it exists: on 2026-12-28 thirty-two rows carried an accepted word in one of those two cells and not one of the packets
measured held a patch. The role that writes the change had no name in the ledger, so nothing was ever written, and the
rows read as a queue. A verdict with no writer is not inventory.

## Why the rule is here and not in the TSV

A `#` comment line inside `docs/DISPATCH.tsv` breaks the desk card-pointer gate: its resolver reads line 0 as the header
(`head.index("card")`) and every later line as a data row, so a comment above the header raises `'card' is not in list`
and a comment below it raises `IndexError`. Measured on 2026-12-25 by running the hook by hand. The rule therefore lives
in this file, and the TSV stays header-plus-rows only.

## The hook in this clone is disabled by config

`git config core.hooksPath` returns `/dev/null` in the desk clone, which disables every hook - the desk pointer gate and
`tools/bridge-prepush.sh` alike. `tools/install-git-hooks.sh` copies the chained hook into `.git/hooks/pre-push`, but
with `core.hooksPath` set to `/dev/null` git never runs it. Unsetting it (`git config --unset core.hooksPath`) is a
per-clone change, and until it is unset no hook on this clone runs at all.

## A column that is empty on purpose says so here

An empty cell has two meanings and the table cannot tell them apart: nobody filled it, or it must not be filled.
On 2026-12-25 main read `landing_commit` the first way - "the schema promises something, nobody writes it" - and
the opposite was true. So every column that is deliberately empty is named here, with the reason and with the gate
that keeps it empty.

| column | filled | why it stays empty | what keeps it empty |
| --- | --- | --- | --- |
| `landing_commit` | 0 of 1052 | the published table never carries a product commit id: a sha in a private repository verifies nothing for a reader without access and leaks a coordinate. The sha lives in the unpublished record; the public cell carries only whether an authorized check backed the claim. | `tools/check-dispatch-verdict.py` prints `LANDING_SHA_PUBLISHED` for any value in the cell, and `tools/check-landing-claim.py`, `tools/check-returned-landing.py`, `tools/check-card-routing.py` and `tools/check-receipt-manifests.py` read the cell as evidence rather than as text. No tool in this repository writes it. |

Measured 2026-12-25: `landing_commit` is the only column with zero filled cells. `clearance` is filled on 1051 rows,
`file_owner` on 1050, `verified_at` on 6, `cleared_by` on 4, `card_file` on 2. Those are sparse, not empty by
design, and a sparse column is a different thing: it means the fact is recorded where it applies.

## Column 20, `card_file`: the queue, not the sentence

The file the lab was given. Until 2027-01-01 the cell was text: at 52b9e4603 its 8 non-empty cells were 4 carrying a
path, a byte size and a line count together, 1 carrying a path and a byte count, and 3 carrying only a path, and no
tool read any of them, so the column looked structural with nothing behind it (OWED 32). 8 is the count of non-empty
cells and 4 is the count of cells that made the measurable claim; the two are different numbers and neither stands for
the other.

A cell that states a byte size and a line count is a claim about bytes, and it carries the queue at its end:

```
<path>, <size> B, <lines> lines @ <40-hex commit>
```

`tools/check-dispatch-verdict.py` reads the blob at that commit, computes its sha256, and prints
`card_file recomputed=size=...,lines=...,sha256=... cell=size=...,lines=... match=yes|no` for every queued row. A
disagreement is `CARD_FILE_QUEUE_MISMATCH`; a claim with no queue is `CARD_FILE_NO_QUEUE`; a queue that is not a
40-hex id is `CARD_FILE_QUEUE_SHAPE`. The first size/lines pair in the cell is the claim, so a cell that also records
an earlier version states the current one first.

One state is neither a pass nor a finding: when no clone in the object set carries the path at all, the run prints
`match=n/a reason=path-not-in-this-object-set` and counts it on the verdict line as `card_file_na`. Those rows keep
their numbers and are named as unmeasured rather than assumed measured, and the summary line names the set that could
not read them - a row that turns red on whichever clones a machine happens to have is a verdict about the machine.
The same cell on a machine that carries the clone prints its `match=yes` line; two scopes, not a disagreement.

Since 2027-01-02 the four gorav cards are measured rather than named. Their cards are filed in goreda/instinct while
this table is in goreda/bridge, so `instinct` joined the default object set and each of those four cells carries, in
its queue, the commit that took its copy. The commit id is not repeated in this document: it lives in the cell, where
the gate reads it, and a hex written into public prose would be a locator nothing here can resolve. G-063, G-065,
G-066 and G-067 all print `match=yes`, and the run reads `card_file_queued=6 card_file_ok=6 card_file_na=0`. Before
that, the same four cells were `card_file_na=4`: they stated a size and a line count that nothing could open.

The queue token is exempt from the `CELL_HEX` scan and nothing else is: the mask is a pin position, the same narrow
exemption the build cell's `run=` got, and a hex anywhere else in the same cell is still a finding.

## Column 21, `acceptance`: a written record, not a directory

<!-- BEGIN GENERATED: acceptance values (docs/bridge/ACCEPTANCE-VALUES.tsv) -->

One of 20 values, on every row, and no empty cell: `accepted`, `not-accepted`, `disputed`, `unrecorded`, `accepted-pending-landing`, `landed`, `derived-not-verified`, `unjudgeable`, `witnessed`, `nothing-to-land`, `no-ledger`, `unmeasurable-here`, `pending-measurement`, `stale-pin`, `accepted-patch-pending-landing`, `accepted-verdict-no-writer`, `declined`, `cannot-land-here`, `accepted-files-pending-landing` and `already-present-in-delivery-tree`.

| value | written when | what it means |
| --- | --- | --- |
| `accepted` | a written source names the card's acceptance | HISTORICAL since 2026-12-26: no longer written; rows carrying it are read as accepted-pending-landing. the card's acceptance is recorded in a file this repository carries; the source of every backfilled row is in ACCEPTANCE-BACKFILL.tsv |
| `not-accepted` | a lab refuses the card, on the day it happens | written at refusal time and never derived retroactively; a refusal that is not written when it happens cannot be recovered afterwards |
| `disputed` | our record and the lab's own word contradict each other | the row stays disputed until a source settles it, and the desk does not count it as accepted while it stands |
| `unrecorded` | no written record names the card's acceptance | the permanent state of a card whose acceptance was never written; it is not a backlog and it does not mean the card was refused |
| `accepted-pending-landing` | a written source names the card's acceptance and no landing commit is on the row | HISTORICAL since 2026-12-28: no longer written; rows carrying it are read as accepted-verdict-no-writer, because on that day 32 rows carried an accepted word in status or acceptance and not one of their packets held a patch. The labs had returned verdicts, not code, and this word said the work was waiting for a landing that never existed |
| `landed` | a written source names the card's acceptance and the row names the landing commit | accepted and in the tree; a row may not say this unless landing_verified carries a verification word (witnessed, recorded or yes - the closed set lives in tools/landing_verified.py, and a word outside it is a red), and tools/check-landed-claims.py refuses it. landing_commit is NOT required: the 2026-12-27 decision stopped publishing it, so the column is empty on every row, and a sentence that asked for it described a check the code does not perform |
| `derived-not-verified` | the acceptance cell was derived from a record that merely names the card, not from a landing statement | main, 2026-12-26: a commit subject that mentions a card id is a record, not an acceptance. Written where a derivation was found and the source does not say the work landed |
| `unjudgeable` | the record that would say what the card asked was removed, so no judgement can be made | main, 2026-12-26: a card whose record was destroyed is not closed. unjudgeable enters no total - not accepted, not landed, not a percentage. Neither green nor red: unmeasurable |
| `witnessed` | a named lane measured the card's landing at a named time, and the row carries that measurement | weaker than landed and still evidence: the landing was measured rather than stated by a written source. Added 2026-12-27 on main's word; a row moved from landed to witnessed has not lost its evidence, which is why tools/check-landing-evidence.py counts it |
| `nothing-to-land` | the card's deliverable is a record or a decision, not a change in a product tree | the card closes without a landing commit because there was nothing to land; it is not a card that failed to land |
| `no-ledger` | the card names work that no ledger row covers | the record exists and no ledger row carries it; the fix is a ledger row, not a verdict |
| `unmeasurable-here` | the measurement cannot be made from this desk and the row says why | b3dc4972b, 2026-12-27: the lab's own ledger uses this class. It is not a failure and not a backlog - it says where the measurement has to be made |
| `pending-measurement` | nobody has measured the card yet and the measurement is still possible | unlike unmeasurable-here this one is ours to close; unlike unrecorded a measurement is expected |
| `stale-pin` | the row's pin no longer names the packet bytes it points at, and the difference is not a real content change | the pin drifted; the work did not change |
| `accepted-patch-pending-landing` | a written source names the card's acceptance and the packet holds the patch the landing will apply | the only accepted state that is inventory: the change exists as bytes, a writer is named, and the landing seat is named; tools/check-accepted-has-a-writer.py refuses this word when the packet holds no .patch or .diff |
| `accepted-verdict-no-writer` | the card is accepted as a finding and no seat is named to write the change | a verdict with no writer is not inventory and not a backlog either: it needs a seat before it needs a landing. main, 2026-12-28: every accepted return names the seat that writes the change and the seat that lands it |
| `declined` | the lab matched the pinned file exactly on the pinned base and measured the claimed behaviour to be absent | the card is declined where it stands, not carried: the desk keeps the packet as the single byte record of that decision and the card does not return to the queue |
| `cannot-land-here` | the card is accepted as a finding and there is no tree in which its change can land | accepted is not the same as landed: the row says where the change would go and why that place cannot take it, so nobody reads the acceptance as a landing |
| `accepted-files-pending-landing` | the return arrived, its measurement is written, and the change is in the return as whole files with no landing commit | THIS IS THE NORMAL STATE OF EVERY LAB RETURN BEFORE IT LANDS, and until 2026-12-30 it had no word: rows borrowed `accepted`, which is historical since 2026-12-26, and a reader had to guess between two meanings. `landing_commit` MUST be blank for this word - if it is filled, the row is `landed` or `witnessed` and this word is wrong. Three refusals come with it, so the word cannot become a way out: a filled landing_commit, a row with no measurement (no n=, no rc=, no named NOT_RUN), and a blank dispatched_at are each red. tools/check-accepted-has-a-writer.py holds all three |
| `already-present-in-delivery-tree` | the card's behaviour is already in the delivery tree, shown by file:line, so nothing is owed | main, 2027-01-02, coined for the four 21-Dec returns: written only where the row carries file:line evidence in the delivery tree and the return's sha256, and no queue entry follows from it. A card that cannot show the behaviour in the tree does not get this class - it is not a place for a card to avoid landing. |

<!-- END GENERATED -->

That block is generated from `docs/bridge/ACCEPTANCE-VALUES.tsv` by `tools/gen-acceptance-doc.py`; edit the list, not
the block, and `tools/gen-acceptance-doc.py --check` fails when the two disagree. `tools/bridge-prepush.sh` runs that
check, so a value added to the table without being named in the list does not reach a push, and
`tools/dispatch-status.py --acceptance` exits non-zero on a value the list does not name.

Decision 12-25 (main, 2026-12-25 11:34): **acceptance is a written record, not a directory.** A `returns/<card>/`
directory is not a record of acceptance. The privacy purge of 071748820 emptied 250 of them to keep product source
off the public bridge, so a count that reads directories falls for a reason that has nothing to do with work, and the
weekly "returns received equals returns held" arithmetic was resting on that. It reads this column now:
`python3 tools/dispatch-status.py --acceptance` prints `ACCEPTANCE rows=1052 accepted=265 not-accepted=0 disputed=2
unrecorded=785 unrecognised=0` and refuses a value it does not know.

Backfill, measured 2026-12-25: 267 rows are `accepted`, each because a written source names the card - `RETURNS-1NS.md`
or `RETURNS-IN2TINCT.md` row, `docs/bridge/CLEARANCE.tsv`, `docs/review/CARD-LANDINGS.tsv`, `docs/bridge/CLAIMS.tsv`.
The source of every one of them is in `docs/bridge/ACCEPTANCE-BACKFILL.tsv`, one row per card with its file and line.
The other 785 rows are `unrecorded`, which says "no written record names this card's acceptance" and does not say
"it was refused".

`disputed` was added 2026-12-25 (main) for the case where our own record says `accepted` and the lab's own word
contradicts it. Four rows carry it, in two pairs. `in2-219` and `in2-223` were backfilled `accepted` from a desk
clearance row (`docs/bridge/CLEARANCE.tsv` 20 and 24), and the peer message of 2026-12-25 07:23 says the lab cannot
confirm it still holds the packet. `implement-lease-acquire-refusal-names-its-reason` and
`implement-scale-refusal-names-which-bound` each carry two dispatch rows, and the peer message of 2026-12-23 06:27
(`peer record 2026-12-23T06:27 #1`) does not confirm receipt: it asks which cards are assigned. A clearance row is
the desk checking the pin; it is not the lab saying it took the card. Where the written record and the lab's own
sentence disagree, the record does not speak: the row says `disputed` until a source settles it, and the desk count of
accepted-and-not-returned reads 91.

Pin join is a hypothesis, not a bond. A peer message that names a packet commit can be joined to the rows that pin
that commit, and on 2026-12-25 that join reached 183 cards from 138 messages. Six of the desk cards it reached were
wrong bonds: the named pin belonged to a service commit or to another card's packet, and the message did not name the
card. A join that is wrong six times in 183 is a candidate list, not evidence that the lab holds the card, and a
reader confirms each one against the message. The nine rows moved to `returned` on 2026-12-25 were read that way, and each row's
`verdict_source` carries the peer record's timestamp rather than a quote. Three gates meet on that cell: the privacy
gate refuses a message id, the source gate refuses a product path and refuses a bare hash of twelve hex or more, and
the verdict's own words carry a path. A timestamp plus `#n` is none of the three and still resolves: n counts lab messages only, in the peer
record's order, and the desk's own outbound messages never shift it. The count is read against the order as it stood
when the row was written, never recomputed: the reference is a snapshot, not a function of a table that keeps
growing.

`not-accepted` has no rows today, and that is a finding rather than an omission: the only way to derive it from the
current record is to read prose for words like "refused", and 11 of the backfilled cards carry such a word in a line
that is about a refusal the card implemented, not about a return the desk refused. A field is not decided by a
sentence, so the value exists and waits for a record that states it in a field.

**`not-accepted` is written at refusal time; it is never derived retroactively** (main, 2026-12-25 11:37). When a lab
refuses a card, the refusal goes into this column on the day it happens, with its date. A refusal that is not recorded
when it happens cannot be recovered afterwards, and a record reconstructed from prose is the defect this column exists
to end. The 785 `unrecorded` rows stay `unrecorded` permanently: that is the correct and final state for them, not a
backlog to clear.

## `docs/CROUPIER.tsv` column 5, `pulled_at`: hand-stamped, and it has no evidence source

Not a DISPATCH column. It is written here because this file is the desk's column contract and the ledger has no other.

`pulled_at` records when the desk decided a return had been pulled. Measured 2027-01-02: nothing in `tools/` writes it.
5,650 data rows carry a value, across 28 distinct stamps, and **5,541 of them carry one stamp**,
`2026-12-12T14:34:12+03:00`, written by the desk in three bulk commits (`73904ddda`, `fa990a1c5`, `f64b03fbe`); the most
recent two values were written by hand in `d26738c14`. There is no lab acknowledgement behind it, no record arriving at
the bridge, and no tool that produces it. The column is the desk's own belief, and it is named as one.

The round's counter is therefore named for what it measures: **`no_pull_evidence`**, which was `unmarked` until
2027-01-02. It counts return directories with no `pulled_at` mark. It does not fall when work is done, and it reads 7 at
this commit: seven return directories that have ledger rows and no pull stamp. A future source of real pull evidence - a
lab acknowledgement, a record arriving at the bridge - gets its OWN column and never this one. Two different facts do not
share a name.

The column itself stays: 109 of its values were written after the bulk stamp, and dropping the column would delete those
records. "No evidence exists" and "no source of evidence exists" are not the same sentence.
