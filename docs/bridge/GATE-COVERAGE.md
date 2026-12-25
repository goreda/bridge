# Which gate looks for what, and in which files

Written 2026-12-25 after a document landed in this directory carrying the class it warns about, and no gate read it.
The reason was the shape of the scope: the scans below walked a LIST of files, so a new file was in nobody's surface
until someone remembered to add it. Two of the four rows are now a DEFINITION, and the difference is the point of
this page. A row that still names files is marked as a list, with the reason it has not moved yet.

| gate | what it refuses or counts | which files, and how that set is decided |
| --- | --- | --- |
| `tools/check-bridge-no-source.py` | a whole source file, a product diff, a long code block, a product path in a record cell, a sha that names no path | every tracked file at HEAD (`git ls-tree -r`), by DEFINITION: nothing is enumerated, so a file added tomorrow is measured. It refuses only on the paths a push changes; the full-tree count rides along as one number. |
| `tools/check-public-coordinates.py` | product coordinates in the desk's records (product sha, product file, `file:line`, `Symbol :NN`, a product directory path, a camelCase case name), and, since 2026-12-25, two classes that may not be present at all: a ref name that is not the default branch, and an object id this repository cannot show | every tracked file under `docs/bridge/`, discovered with `git ls-files`, plus the root desk records discovered by name (`QUEUE*`, `RETURNS*`, `INBOX*`, `LAB-BOARD*`) and `docs/DISPATCH.tsv`. By DEFINITION: a new document is in the surface with no edit to the gate. |
### A step skipped because the step before it failed is not a pass

Written 2026-12-26 by the ops seat, from the workflow's own run list and its step log. The `bridge privacy gate` workflow
has failed at step 5, `python3 tools/test-check-card-privacy.py`, on every push since 2026-12-25T13:06:33Z; its last green
run was 2026-12-25T13:03:59Z, and of the last hundred runs 42 failed and 53 succeeded. Step 6,
`python3 tools/check-bridge-privacy.py --root .` - the whole-tree product-source and commit-message scan - is SKIPPED
whenever step 5 fails, so it has not run in CI since then. What covered the gap is prepush's own run of
`tools/check-bridge-no-source.py`, and that measures only the paths a push changes.

The cause was the self-test, not the gate it tests. Its fixture repository carried no base ref at all, and until the base
resolution change of 2026-12-25 a gate with an unresolved base printed a green line with a zero in it. So the self-test had
been green while measuring nothing, and the commit that made an unresolved base red turned that into five reds saying the
same thing about the fixture. The fixture now carries the base ref the gate reads, that ref moves when the fixture's cut
lands, and the self-test checks the ref resolves before it runs the cases that need one - so a fixture that loses it fails
once, under its own name, instead of five times under the gate's.

A workflow whose failing step hides the step behind it has to say so in the record until the first is green again: in a
summary, a skipped step and a passing step look the same.

### A hot file gets one writer, or one patch

Written 2026-12-25 (main), after one file was cut against three times in an evening. `tools/check-packet-manifest.py`
had three writers with no order between them: each landed a change, and each landing invalidated a patch that had
already been cut, verified and reported. Three verification cycles, and one evening of a seat asking which cut was the
real one.

The rule: **a patch that modifies a hot file - one that other patches in the queue also modify - either lands first or
is not cut separately.** A cut is a claim that what it applies onto exists on the origin branch; a second writer to the
same function makes that claim false without anybody being wrong. The cost of waiting is minutes; the cost of two cuts
in flight over one file is every number in both reports becoming provisional.

How to apply it without a meeting: before cutting, name the files the patch touches and check whether anything else in
the queue touches them. If something does, either take the file for this round (the other patch waits) or fold the
change into the patch that is already cut. Both are cheap. Cutting anyway is the expensive third option.

### An empty scope is not a pass and not a failure

Written 2026-12-25 (main), after a day of greens that were about nothing. A gate has three outcomes, not two:

- **pass** - it looked, and what it found was clean. The verdict line carries the count and the scope it read.
- **red** - it looked, and what it found was not clean, or it could not look. A base that does not resolve is red and
  prints no count (`BASE_UNRESOLVED`, `tools/gatebase.py`): "could not resolve its base" is its own outcome.
- **empty scope** - there was nothing to look at. Not a pass, not a failure, and exit 0. The verdict word is `NOTHING`
  and it carries the reason: `PACKET_NO_BASE_BYTES_NOTHING files=0`, `PACKET_BASE_NOTHING files=0 (no cut directory
  this tree adds or changes)`, `RETURNS_ROW_SHAPE_NOTHING rows_checked=0`, `RECEIPT_MANIFEST_NOTHING receipts=0`,
  `SPEC_ABSOLUTES_NOTHING specs=0`.

The rule that decides between the last two: **if the empty scope is a consequence of not having looked, it is red; if
it is a fact about the tree, it is NOTHING.** `check-packet-carries-base` and `check-packet-no-base-bytes` are red with
`BASE_UNRESOLVED` when a cut is present and the base is missing, because that is "I could not look"; the same gates
say NOTHING when the tree holds no cut, because that is "there was nothing to look at". The two must not be collapsed:
a reader has to be able to tell them apart from the line alone.

`tools/bridge-prepush.sh` counts the NOTHING verdicts and prints them on the pass line - `PREPUSH_OK gates=7
nothing=4` - because a green over four gates that had nothing to do is a different animal from a green over seven
real verdicts, and until 2026-12-25 nobody could tell them apart.

| `tools/check-rule-examples.py` | a rule illustrated with a real coordinate instead of an invented one | a LIST: `docs/bridge/DESK-RULES.md` and `docs/bridge/CUT-SOURCE-RULES.md`. Not yet moved to a definition; a third rules document would be unread. |
| `tools/check-no-desk-locators.py` | a locator into a private record inside a public row | a LIST of six surfaces (`docs/DISPATCH.tsv`, `docs/bridge/CLEARANCE.tsv`, `RETURN-CORRECTIONS-20261224.tsv`, `SOURCE-BASIS.tsv`, `UNDISPATCHED-PACKETS.tsv`, `BLOCKED-ON-FREEZE.tsv`). Not yet moved; the rows it reads are the desk's tables, not prose. |

## What the two new classes are, and why they are the ones that may not be present

A ref name other than the default branch is a fetch a reader can run: `origin/<name>` takes a stranger to a tree the
document is describing. Measured across the surface on 2026-12-25: 98 ref names, every one of them the default branch,
so the class is empty today and was not empty in the document that landed that morning.

An object id framed as an object (`commit`, `blob`, `tree`, `sha` followed by a hex token) is the other half: the
reader is told what the id is and can ask for it. The gate splits those ids by whether this repository can show the
object. The ones it can are this repo's own bookkeeping and are counted. The ones it cannot are listed, one id per
line, in `docs/bridge/OBJECT-ID-BASELINE.tsv`: that list may only go down, and it is a list of ids rather than a
count because a count-based exemption stays green when one id leaves and another arrives.

The list may only shrink, and the gate holds that against the list's own history rather than against the surface it
bounds. Three rules, and the third is the one that closes the hole:

- an id in the surface and not in the list is refused, by file and line;
- an id in the list that has left the surface is a paid debt: green, and the line must come out in the same commit;
- a line added to the list is refused by name. The list at HEAD and the list HEAD inherited are compared with each
  other, so writing a new id into the list in the same commit that publishes it is exactly what fails.

Without the third rule a new id would be admissible by adding a line, which is how an exemption list stops being a
record of what was grandfathered and becomes a way to grandfather anything.

## The two directions, measured

Each line is one run, its exit code read without a pipe.

- clean surface: `rc=0` route=0 object_gone=31 object_new=0 baseline_grew=0 baseline_paid=0
- a non-default ref name planted in a document: `rc=1` route=1, refused with its file and line
- an object id planted that this repository cannot show: `rc=1` object_new=1
- a line added to the list: `rc=1`, refused by name as a growth
- a line deleted from the list while its id is still in the surface: `rc=1`, refused as a new id
- that id removed from the surface and its line deleted with it: `rc=0`, object_gone=30
- after each revert: `rc=0`, the numbers back where they started

## The gate needs its private input, and that is the design

`check-public-coordinates.py` reads its two baselines - the object ids and the coordinate digests - from the private
gate input through `BRIDGE_GATE_INPUT`. Without it the gate reports NOT_RUN and exits 2, which outranks a finding so
it can never read as a green. That is the design and not a break - a baseline that publishes the values it withholds
is a publication, and a gate that passes without reading its input is a gate that measured nothing.

**Where it runs, corrected 2026-12-25 (main).** This section used to say that a host without the gate input cannot
push, and told the reader to set `BRIDGE_GATE_INPUT` before a pre-push run. That was wrong about the path: the only
caller is `docs/bridge/precut.sh` line 340, on the cut path. `tools/bridge-prepush.sh` does not call it - grep count
zero - so `BRIDGE_GATE_INPUT` is not needed for a push and a push is never measured for product coordinates.

The hole, by name: **the push path is not measured for product coordinates.** A change that carries a product sha,
a product file, a `file:line` or a `Symbol :NN` can reach `main` through a push that the cut-time gate never saw.
This document says so rather than describing a guard that is not in the path it names, because a document that
says a gate guards a path it never sees is how a red gets missed later. Closing it means putting the gate input in
the push box first and then wiring the gate into `tools/bridge-prepush.sh`; doing both at once would add a gate that
turns every push red.
