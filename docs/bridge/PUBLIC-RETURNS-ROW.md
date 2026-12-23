# What a public bridge file may say

The bridge is public. The repositories it works on are not. So the rule is about the bridge as a whole, not about one
document: no identifier from a private repository appears in any file a lab can read.

That covers, wherever it appears: commit ids, run ids, paths inside the private repository, sizes, hashes, line counts, and
any count or name of the files a return carried. A run in a private repository is the same class of identifier as a commit in
one - neither tells a reader anything they can use, and both tell them something about a repository they cannot open. What a
public file may say about such material is that it is held privately by the desk and not published here, and on what date the
work happened.

For a row in `RETURNS-1NS.md` or `RETURNS-IN2TINCT.md` this means the row carries the card, the lab, the date, the verdict -
which is the desk's disposition of the return in the desk's own words, never the lab's finding - the evidence class in one
clause, the card commit, and that the private return is held by its holder with no publication approval - and nothing that
lets a reader describe what the private repository contains.

## The instrument

The test is not a value list. It is a reader who has never seen the private repository, asking what the row told them about
it. If that reader can describe what the private repository contains, the row is wrong.

This is written down because the value sweep that cleared the 0735 row found zero hits while the row was leaking: the sweep
looks for a short list of strings already known, and a row that leaks by describing contains none of them. No list of values will ever
catch a sentence that says too much. A reader will.

## Where the state lives

A row's state names what it waits on - `returned-not-verified`, `returned-unlanded awaiting-lab`,
`returned-accepted awaiting-tree`, `held-privately` - and it is information, not a placeholder. An empty state cell is a cell
someone fills later with a guess.

Note on where this rule is recorded: `docs/bridge/DESK-RULES.md` is the desk's own rule file and the next change to it comes
from another seat, so the rule lives here until that seat carries it across.

## Whose sentence the verdict cell carries

A public row may say what the desk did with a return - received, accepted, refused, held, landed - and may name the packet and
the manifest digest it did it to. It may not say what the lab found. The test is whose sentence it is, not how many words it
has: `ACCEPT` is the desk's disposition of a return, while a word like `assertion-cannot-be-true` is the lab's finding about
their own reading, and a finding given to us on private terms stays with its holder. A row that carries the lab's word and a
note saying no publication approval was given publishes the finding and states the problem in the same sentence.

If you cannot tell whose sentence it is, it does not go in. That is the rule for the case the examples above do not cover, and
there will be one: a cell whose author is unclear is not a cell to resolve by reading it charitably.

Three times on 2026-12-23 the same shape appeared in a different place: a record that is right in the private ledger and
becomes a disclosure the moment it is copied into this file. So before writing a returns row, ask which tree it will be read
in; if the answer is this one, the pointer travels and the finding does not.

On the list and not yet changed: the two long rows above the 0735 row publish a return archive digest and a measured manifest
digest beside a file path and a line count. A digest of a private return is a coordinate as surely as a path is - a reader who
holds it can match it against anything they later obtain - so those cells are the next pass, not a settled shape.
