# Block: the shipped mpv surface inventory cannot be reproduced at the revision it names

**Its names describe this tree; its `file:line` references do not. Line-level identity from the shipped
1,079-row table does not reproduce at `a8153e1a`; name-level does, with zero names lost and five added.**

Measured today against gor `a8153e1a6654b3c6143a6669b77055cef88b3b69`, with the inventory generator
that ships in that tree.

- The generator's two Swift passes scan `Sources/gor/*.swift`, which matches **zero** files at this
  revision: every Swift source sits one directory down. Its output is 522 rows, from the Lua scripts
  and `input.conf` only.
- With both passes made recursive, the generator produces **1,091** rows, byte-identical across two
  runs (sha256 `8c68135a2be4f497b720e00e...`).
- Against the shipped **1,079**-row table: **435** rows identical, **644** shipped rows do not
  reproduce, **656** rows are new, **0** names lost, **5** names added.
- Row movement, in two bases, both defined and both reproduced by `histogram.py` beside this file:
  - **all groups**, every `(kind, name, file)` group present on both sides, rows paired by rank:
    **460** groups, **1,005** shifts, `+0: 404`, `+3: 193`, `+75: 58`, `+5: 41`, with 710 of
    1,005 within plus or minus 5 lines. Its tail above +5 is not a measurement of file movement:
    pairing by rank inside a multi-row group can join two unrelated occurrences of one name.
  - **single-line groups**, only groups with one row on each side, where no pairing rule is needed:
    **292** groups, `+0: 145`, `+3: 46`, `+4: 11`, `+214: 11`, with 212 of 292 within plus or minus
    5 lines. This is the basis to quote when a single number is needed, and an independent count on
    it agrees with its three most frequent shifts.
- The shipped table cites two paths that exist nowhere in this tree,
  `Sources/gor/gor/DragDropHandler.swift` and `Sources/gor/gor/InputController.swift`.
- The naming is asymmetric at file level too: the shipped table names **8** files the regeneration
  does not name, and the regeneration names **1** the shipped table does not
  (`Sources/gor/Player/Input.swift`). Two tables that disagree on which files exist are not
  describing the same tree.

**The decision:** the regeneration at this revision is the authority for new work. The old table is
evidence of a provenance problem, not a target to match, and it is not being reconciled row by row by
hand.

**Open question for the record:** which revision or tree produced the shipped 1,079 rows, and does its
line identity hold there? Not answered here, and not guessed.

Revision note: the first cut of this block carried one shift histogram with no stated counting basis.
That number is withdrawn. The two bases above replace it, and a reader can reproduce both by running
`histogram.py` in this directory.

Every affected row is listed by name in `delta-not-reproducible.tsv` and `delta-new.tsv` in
`deliveries/gor-inventory-provenance-20261219/`.
