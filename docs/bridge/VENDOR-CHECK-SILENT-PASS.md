# A check that reports success without comparing what it was asked to compare

A check that answers a question nobody asked is not a check. The one this note is about takes two arguments naming a source
and a revision, reads neither, and prints nothing at all when the comparison it does make comes back clean - so its green
cannot be told apart from a run that compared nothing.

Measured 2026-12-24: called with both arguments it printed nothing and exited 0, and the same check asked for a real
comparison refused before producing any count. The flag has therefore never given anyone the answer it appears to give, and
its green is about a record the caller did not ask about.

The silence is what makes it invisible: a check that prints nothing on success cannot be audited afterwards, and the reader
has no way to tell "no drift" from "nothing was compared".

This is a note, not a card. No packet was cut for it, it has no queue row and no DISPATCH row, and no lab will return a
verdict on it. The fix belongs to the repository that owns the check.

What the fix should do, in the shape this desk asks for elsewhere:

- the flag either performs the comparison or refuses the arguments that name a source and a revision. A refusal is a
  control; a silently ignored argument is not.
- a check prints its own line on every run, green or red: what it compared, how many files it compared, how many changed,
  and which record it read.
- a run that could not compare - a file the delivery declares as its own that upstream has since moved, a revision it
  cannot read, a destination it cannot open - says which of those it was and does not exit 0.

## A field named like a guarantee that is only a comparison

A refresh report carries a field whose name says a set of paths is unchanged, while its value says the tree's bytes equal
upstream's bytes at the revision being refreshed to. Those are different claims, and a reader meeting a false beside a green
exit reads a broken guarantee.

It is a report and not a gate, on purpose. Nothing reads it, and a false is expected whenever upstream has moved one of the
paths it names - it repeats what the report's own changed list already says.

It should be named for what it measures. It should not be made to fail the run: making it fail would block every legitimate
move of the paths it names, one of which a current card exists to change, and a control that fires on the change you want is
a control someone disables in a hurry - after which it protects nothing at all. A field named for what it measures, printed
where a reader meets it, is worth more than a gate nobody can pass.
