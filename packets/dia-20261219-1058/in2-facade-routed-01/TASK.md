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

    GOR_ROOT=<gor checkout> sh run.sh   # -> REGEN_IDENTICAL names+, LEDGER_WRITTEN covered=235 unsupported=844,
                                        #    LEDGER_OK 1079 row(s), SITES rows=159 static=159 alias=0 dynamic=0, SITES_OK

Two measurements the packet makes on every run, and their numbers at this cut:

- the generator run twice at the same revision produced **identical** tables (sha256 `d53bb42593c2011f2faf720970ba900be6c582b08d1f2d545d67da6a0f8cca86` both times);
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

## The second table: `routed-sites.tsv`

A name match does not decide per-type routing, and that is your finding, so the generator now emits a
second table. One row per routed **call site**, five columns: the routed name, the inventory type
where it can be determined, the operation (`command`, `property-get`, `property-set`,
`property-mutate`, `property-observe`), the call site as `file:line`, and a status that says how the
row was determined - `static`, `alias` or `dynamic`.

At this cut, measured:

- **159 site rows**, all `static`: the name is written at the site;
- **0 `dynamic`** and **0 `alias`**: no interpolated command array exists at this revision, and no
  site matches one of the inventory's two source-constant rows. The generator emits those statuses
  when it finds them; it does not invent one here;
- **7 rows carry an inventory type**, **152 do not**. The join is exact on `(name, call site)` and
  the inventory's sites come from a different root layout, so most do not meet. A blank type is the
  honest answer: the row is still a routing claim, it just cannot be typed from the inventory.

Two things stated rather than implied:

1. **Aliases and dynamically constructed rows are out of scope for this table unless the generator can
   resolve them statically.** When it cannot, they appear with status `dynamic` and are **not decided
   either way** - no `covered`, no `unsupported`. A row that says dynamic is worth more than a row
   that guesses.
2. **A row decided from a call site is a claim about routing at that site**, not about runtime
   support.

Both tables regenerate on every run and both are compared byte for byte: two runs at this revision
produced identical `routed-sites.tsv` (sha256 `00d497d334d714a59dd9ee373459c0bce33a5e8daf50cbf130a40932a9c9f548`).
