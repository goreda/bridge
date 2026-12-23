# What a public bridge file may say

The bridge is public. The repositories it works on are not. So the rule is about the bridge as a whole, not about one
document: no identifier from a private repository appears in any file a lab can read.

That covers, wherever it appears: commit ids, run ids, paths inside the private repository, sizes, hashes, line counts, and
any count or name of the files a return carried. A run in a private repository is the same class of identifier as a commit in
one - neither tells a reader anything they can use, and both tell them something about a repository they cannot open. What a
public file may say about such material is that it is held privately by the desk and not published here, and on what date the
work happened.

For a row in `RETURNS-1NS.md` or `RETURNS-IN2TINCT.md` this means the row carries the card, the lab, the date, the verdict,
the evidence class in one clause, the card commit, and that the private return is held by its holder with no publication
approval - and nothing that lets a reader describe what the private repository contains.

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
