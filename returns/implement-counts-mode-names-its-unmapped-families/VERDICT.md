# implement-counts-mode-names-its-unmapped-families - the desk's verdict

**Label: (b) the measurement holds against the tree, and nothing is owed to a landing.** Written 2027-01-02.

**What the return claims.** In `--counts` mode the gate can place every violation it emits on a `(path, rule)` key;
the families it cannot place are either unreachable in that mode or the mode's own refusal.

**What the desk measured.** The file the packet carries, `files/gate.sh` (556 lines, sha256 `08fff5a5...`), is
byte-identical to the tree's `archive/gor/tools/check-structure.sh` at `a90add0ddd` (556 lines, 27444 B, sha256
`08fff5a5...`). The lines the card rests on are there: `:177` `g12 = is_gor and files_list is None and not
counts_mode`; `:468` `def rule_of(v):`; `:486` `def count_key(v, root):`; `:488` the zero-valid-header branch. The
measurement holds.

**A defect in the card's header, recorded here rather than smoothed over.** The card's `Base:` line names
`0c4100db1`, which is a commit in the bridge clone, not a gor revision; the gor tree does not contain that object. The
card's content is right and its base line points at the wrong repository.

**Why (b).** This is a measurement card: its deliverable is the reading, the reading is right against the delivered
bytes, and a landing would be a change the card does not ask for.
