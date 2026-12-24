# The vendor check that takes two arguments and reads neither

`sync-gorav-vendor.py --check` accepts `--source-repo` and `--revision` and uses neither. The check branch is
`bad = drift(a.dest)`, then exit 1 if the list is non-empty and 0 if it is not; nothing in that branch reads the two
arguments. So `--check` answers one question - does the vendored tree match the lock recorded inside it - and prints
nothing at all when the answer is yes.

That is a control reporting success for a question nobody asked. Measured 2026-12-24, on the delivery ref of the
instinct tree with a gorav clone beside it:

- `--source-repo <clone> --revision aa2c2964... --dest <vendored tree> --check` printed nothing and exited 0. The
  revision was not looked at.
- The same tool without `--check`, at `ffd7a52...`, printed a refresh report: 16 changed of 622 files, 23 preserved
  local paths, `prior_revision 93098b7d3a...`. At `aa2c2964...` it refused at a declared adaptation upstream had
  moved and computed nothing.

So the flag has never given anyone a drift answer, and its green is about the lock rather than about any revision.
The silence is what makes it invisible: a check that prints nothing on success cannot be audited afterwards, and
the reader has no way to tell "no drift" from "nothing was compared".

This is a note, not a card. No packet was cut for it, it has no queue row and no DISPATCH row, and no lab will
return a verdict on it. The fix belongs to the repository that owns the tool.

What the fix should do, in the shape this desk asks for elsewhere:

- `--check` with `--source-repo` or `--revision` either performs the comparison or refuses the arguments. A refusal
  is a control; a silently ignored argument is not.
- a check prints its own line on every run, green or red: the revision it compared, the number of files it
  compared, the number that changed, and the lock it read.
- a run that could not compare - a declared adaptation that upstream moved, a missing revision, an unreadable
  destination - says which of those it was and does not exit 0.
