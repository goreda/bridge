# implement-two-gates-that-count-what-they-judge - a green over one row is not a green

Block dia-20261230-0945, cut by the croupier on 2026-12-30 at 09:45 +03; card
`implement-two-gates-that-count-what-they-judge`. Module: bridge. Size S2. integrator: desk
target file: `tools/check-accepted-has-a-writer.py` and `tools/check-landed-built.py`
target tree: bridge
toolchain: python3 (standard library); no product toolchain and no product tree
result line: `GATES_POPULATION_OK accepted_judged=32 landed_rows=14 markers_named=14 markers_found=14`
runnable: yes - both gates and the ledger they read are in this tree at tip `a52d7618c`; the run needs nothing outside the repository

**The one sentence this card exists for.** A gate that judges one row and prints a pass is not a gate: its green is
indistinguishable from a green over nothing, and the two gates this card names are in exactly that state today - one
judges a single row, the other cannot find the marker it looks for and says so per row instead of once.

## Measured at the cut, at bridge tip a52d7618c

`python3 tools/check-accepted-has-a-writer.py` prints:

    ACCEPTED_WRITER_OK judged=1 older_rows_left_alone=31

One row judged, thirty-one rows left alone by the cutoff rule, and a pass. The population the gate can see is 1, and
a rule that is green over 1 row is one edit away from being green over none. The gate IS wired into prepush
(`tools/bridge-prepush.sh:334`), so a defect here refuses a push - which makes the empty population worse, not better.

`python3 tools/check-landed-built.py` prints:

    DISPATCH.tsv LANDED_NOT_BUILT implement-a-privacy-certificate-issued-at-intake status=landed written 2026-12-29T13:00:00+03:00 and no build verdict exists: from the cutoff that row is `pushed-unbuilt`, not `landed`
    DISPATCH.tsv MARKER_MISSING implement-in2-194v2-surface-intent-consumer says landed and no marker line exists: the claim cannot be re-measured from here and nobody is told where it can be
    DISPATCH.tsv MARKER_MISSING implement-1ns-280-sub-file-paths says landed and no marker line exists: the claim cannot be re-measured from here and nobody is told where it can be
    DISPATCH.tsv LANDED_NOT_BUILT implement-1ns-280-sub-file-paths status=landed written 2026-12-30T08:45:00+03:00 and no build verdict exists: from the cutoff that row is `pushed-unbuilt`, not `landed`
    LANDED_BUILT_RED landed_rows=14 findings=16

Ten landed rows have no marker line the gate can find, and the gate's own sentence says why that is a finding: the claim cannot
be re-measured from here. The marker search is bound to one file, so a row whose marker lives anywhere else reads as
unmarked. And this gate is wired into no run - `tools/bridge-prepush.sh` does not call it, and `tools/test-gate-mutants.py`
is the only other file that names it - so its red is seen by whoever runs it by hand.

## What the card asks for

1. Both gates print their population as a number on their own pass line, and a pass is allowed only when that number
   is greater than zero. `judged=1` stays visible; what changes is that a run with `judged=0` is red rather than
   `..._OK judged=0`.
2. `check-landed-built.py` finds a marker by the rule the record states, not by one file: a row may name its marker
   where the marker actually is, and a row that names none is a finding by name - not every row in the ledger read as
   unmarked because the search started in a file that does not hold them.
3. `check-landed-built.py` is wired into a run, or the card names the run it joins - prepush or a round step - because a gate nobody
   calls is a gate whose red is a fact nobody reads.

## Acceptance

`bash run.sh` in this packet prints `GATES_POPULATION_OK accepted_judged=<n> landed_rows=<n> markers_named=<n>
markers_found=<n>` with every number greater than zero, and prints the two gates' own lines beside it. A gate whose
population is zero prints a red line and the run fails. The run at the cut prints the state above, and that is the
measurement this card was cut on.
