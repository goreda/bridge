# Which gate looks for what, and in which files

Written 2026-12-25 after a document landed in this directory carrying the class it warns about, and no gate read it.
The reason was the shape of the scope: the scans below walked a LIST of files, so a new file was in nobody's surface
until someone remembered to add it. Two of the four rows are now a DEFINITION, and the difference is the point of
this page. A row that still names files is marked as a list, with the reason it has not moved yet.

| gate | what it refuses or counts | which files, and how that set is decided |
| --- | --- | --- |
| `tools/check-bridge-no-source.py` | a whole source file, a product diff, a long code block, a product path in a record cell, a sha that names no path | every tracked file at HEAD (`git ls-tree -r`), by DEFINITION: nothing is enumerated, so a file added tomorrow is measured. It refuses only on the paths a push changes; the full-tree count rides along as one number. |
| `tools/check-public-coordinates.py` | product coordinates in the desk's records (product sha, product file, `file:line`, `Symbol :NN`, a product directory path, a camelCase case name), and, since 2026-12-25, two classes that may not be present at all: a ref name that is not the default branch, and an object id this repository cannot show | every tracked file under `docs/bridge/`, discovered with `git ls-files`, plus the root desk records discovered by name (`QUEUE*`, `RETURNS*`, `INBOX*`, `LAB-BOARD*`) and `docs/DISPATCH.tsv`. By DEFINITION: a new document is in the surface with no edit to the gate. |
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

Both directions of that list are red. A padded line and a paid-off line look identical from inside the gate, and the
file is the only record of which ids were grandfathered, so a stale entry cannot be told apart from a widened list.

## The two directions, measured

Each line is one run, its exit code read without a pipe.

- clean surface: `rc=0` route=0 object_gone=31 object_new=0 baseline_stale=0
- a non-default ref name planted in a document: `rc=1` route=1, refused with its file and line
- an object id planted that this repository cannot show: `rc=1` object_new=1
- a baseline line padded with an id the surface never carried: `rc=1` baseline_stale=1
- after each revert: `rc=0`, the numbers back where they started
