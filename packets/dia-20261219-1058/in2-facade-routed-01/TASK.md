# in2-facade-routed-01 - the routed name table, so a per-row decision can cite something

Product-development material under the owner's grant. Names only: no bodies, no signatures, no
implementation, no credentials, no licensed fonts, no user data.

**Why this replaces the declaration packet.** You were right: a protocol declaration does not say
which individual commands are supported, so a per-row decision cannot be grounded on it. This packet
carries the table that can ground one.

- **`routed_names.py`** - the generator. It reads the Swift that emits IPC commands and extracts the
  name the product actually routes, one per line, sorted, with the files that route it. It is in the
  packet so you can regenerate the table and see it is derived rather than hand-written.
- **`routed-names.tsv`** - its output at gor revision `a8153e1a6654b3c6143a6669b77055cef88b3b69`. The header carries the revision and the
  source range.
- **`inventory-rows.tsv`** - the whole inventory, undecided.
- **`ledger_from_table.py`** - the decision rule: a row is `covered` when its name appears in
  `routed-names.tsv`, `unsupported` when it does not, and the table is the citation.

**The claim, exactly.** A name in the table is a claim about **routing**: the product sends this name
to the backend. It is not a claim about runtime support, and it is not a claim that the backend
honours it. If a name is routed and does not work, that is our finding.

**Scope answer: the whole inventory is in scope**, not only the ten rows the engine file touches, as
long as the decision is made against this table.

    GOR_ROOT=<gor checkout> sh run.sh   # -> REGEN_IDENTICAL, LEDGER_WRITTEN covered=235 unsupported=844, LEDGER_OK 1079 row(s)

Two measurements the packet makes on every run, and their numbers at this cut:

- the generator run twice at the same revision produced **identical** tables (sha256 `c1519203f6253ad3073b7c7b9d397608e79f90d965db36d68e637d04f505d6ff` both times);
- the table carries **56** names and the inventory **1079** rows over **232** distinct names; **176**
  inventory names are absent from the table, listed in `absent-names.txt` so they are visible rather
  than silently missing.

**Sensitivity, measured at this cut, and stated as what it is.** Deleting one name from
`routed-names.tsv` and re-running moved eleven rows from `covered` to `unsupported` (235 -> 224,
844 -> 855). The ledger is genuinely decided by the table, not by anything hand-written into it. This
is a sensitivity check, not a red arm: the ledger stays well-formed, so the run still ends `LEDGER_OK`.
The red arm proper is the generator's: change the source and the regenerated table stops matching
`routed-names.tsv`, and `sh run.sh` prints `REGEN_MISMATCH` and exits 1.

Limits: the table is derived from source text, not from a running product. A name routed through a
dynamic expression the pattern does not match will be absent, which is why the absent list is
published with the table instead of being hidden.
