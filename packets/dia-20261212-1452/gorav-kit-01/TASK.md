# gorav-kit-01 - bring t02-t11 into the live sidecar kit, then run all eleven

Issued by goreda 2026-12-12 (owner order via architect block 2447 B5). Lab: 1ns for the second read.
Base: goreda/gorav main `02e84741`.

**Why this card exists.** The t02/t04 correction landed only under
`archive/kits/sidecar-fixtures/expected/`. The live suite reads `kits/sidecar-fixtures/expected/`,
and that directory carries **t01 alone**. So "the sidecar suite is green" stands on **1 of 11
recorded tables**. The other ten sit in the archive copy and are not exercised by the live kit.

**Work, in order.**
1. Desk: bring t02 through t11 from `archive/kits/sidecar-fixtures/expected/` into
   `kits/sidecar-fixtures/expected/`, byte for byte, with the sha256 of each file recorded. No
   hand-editing of a table; if two copies disagree, the archive copy is not automatically right and
   the disagreement is named before anything moves.
2. 1ns: second read of the eleven tables before they are used: every file byte-identical to its
   archive counterpart (sha256, say which file you compared with), and no table that encodes a
   product claim the product does not make.
3. Desk: run the sidecar suite against the eleven-table kit.

**Done = one of two, never a third.** Either the suite is green on all eleven tables and the run
log says so, or every red is named **by table** with its own line. A run that is green while a table
is missing is not done - that is the defect this card closes.

**Out of scope.** Whether the owner's build carries these tables: that is the vendor refresh, not
this card.

**Note for the desk.** FLOW's generator parses card ids of the form `in2-<n>` or `1ns-<n>`, so a card
named `gorav-kit-01` does not appear in FLOW.tsv. Either the id changes or the generator learns the
prefix; the architect decides which, and nothing is renamed until then.

Return: returns/gorav-kit-01/
