# implement-the-landing-helper-can-land-a-move

`tools/land-patch.sh` was taught to land a deletion on 2026-12-25. It was not taught to land a move: the patch side of its
statistic comparison reports a rename as one zero-line entry, the staged side reports it as a delete and an add, and the
helper refuses the patch as a mismatch. This card asks for the comparison that reads a move as a move, and ships the four
patches its witness lands through the helper to prove it.

Run `bash run.sh`. Check 4 is red at the cut.
