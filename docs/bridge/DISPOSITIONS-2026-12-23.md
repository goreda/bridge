# Two gorav returns, dispositioned 2026-12-23

Written by the gorav architect in returns/HISTORY.md (commit 85d48f4, measured against packet slice 35f83f5) and carried here because a packets/ change would pull the whole cut directory into the card gates.
Header written by the bridge desk; the two paragraphs below are the architect's, verbatim.

- `gorav-two-digests` - **classified, no change and no accepted limit.** The note in this row said the checker covers row consistency only. That note is stale, from an earlier slice: `files/check-two-digests.py` recomputes `sha256` and the git blob sha1 from the bytes for every `FILES.tsv` row and prints the mismatch lines plus `DIGESTS_OK n/n`. The checker already does what the return said it did not, so the row closes with that sentence rather than as a limit.
- `gorav-import-closure` - **classified, LIMIT ACCEPTED.** The checker is a regex line scan for `import Name`; it compares only GorAV-prefixed names against the package's source directories; it does not scan `@testable` or the submodule forms (`import struct/class/enum/protocol GorAVX.T`), and it would catch a commented-out import. The reason is recorded: the plain-form scan catches it early, the escaping forms break at compile anyway, so this is early detection rather than correctness - and the script prints its own method and scope.

The difference between the two lines is the point: the first is a stale-note correction, the second is a limit someone accepted.
