# in2-facade-regen-01 - decide the ledger on the regenerated inventory, at the same revision

Product-development material under the owner's grant. Names, call sites and decisions only: no
bodies, no signatures, no implementation, no credentials, no licensed fonts, no user data.

## Why this card exists

Your H-0999 found the shape of the problem: 94 of 1,091 rows agree with the typed-site table and the
rest are undecided, because the two artifacts were built on different line references.

This packet does not carry your 997 undecided rows and does not decide them for you. It gives you a
decision base: one rule, one decider, and the row-level result of applying it to both inventories at
the same revision, so your own rows can be decided against something you can run.

The shipped 1,079-row table cannot be reproduced by the generator that ships with it: at `a8153e1a`
that generator's Swift globs match zero files. With both globs recursive it produces 1,091 rows,
byte-identical across two runs. The regeneration is the reference for new work; the old table is
evidence of a provenance problem, not a target to match.

## What the packet carries

`decide_regen.py`, and nothing else in the way of logic:

- `TYPED` - the name is routed, and the row's file and line match a routed site for that name;
- `NAME_ONLY` - the name is routed, but no routed site matches that file and line;
- `NOT_ROUTED` - the name is not in the routed name table.

`--explain` prints the one normalisation the matcher applies: the shipped inventory's site paths
carry an `archive/gor/` prefix that the routed tables do not, so it is stripped on both sides before
matching. That rule is the whole difference between a typed row and a name-only row.

`--changes` compares two inventories and writes the rows whose typed status differs, named one per
line, in both directions:

- `typed-regen-only.tsv` - **129** rows typed in the regenerated inventory and not in the shipped one;
- `typed-shipped-only.tsv` - **1** row typed in the shipped inventory and not in the regenerated one
  (`property-set speed Sources/gor/UI/MenuActions.swift:250`).

The packet also carries a three-row fixture and a self-check, so the decider is verified before it is
pointed at anything real:

    sh run.sh    # -> SELFTEST_OK decide ..., SELFTEST_OK compare ..., the two DECIDED runs, COMPARE,
                 #    and TYPED_SETS shipped=7 regen=135 both=6 regen_only=129 shipped_only=1 same_key_flips=0

## The pins

- gor revision: `a8153e1a6654b3c6143a6669b77055cef88b3b69`
- regenerated inventory: `deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv`
  (sha256 `8c68135a2be4f497b720e00ee6b8a2e7cb6defc55fc4577993cc6495abd3d469`, 1,091 rows)
- shipped inventory: `snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69/archive/gor/Tests/PlayerBackend/mpv-surface.tsv`
  (1,079 rows)
- routed tables: `packets/dia-20261219-1058/in2-facade-routed-01/files/routed/routed-sites.tsv`
  (159 site rows, sha256 `00d497d3...`) and `routed-names.tsv` (56 names, sha256 `d53bb425...`)

## Our numbers, as claims for you to check

Measured with this script at these pins:

- shipped inventory: `typed=7 name_only=228 not_routed=844`
- regenerated inventory: `typed=135 name_only=95 not_routed=861`
- across the two: `typed_left=7 typed_right=135 groups=460 typed_groups_changed=86`

The net difference is +128, and a net difference is not a row set. The row set, measured:

- **6** rows are typed in both inventories, at the same `(kind, name, file, line)`;
- **129** rows are typed only in the regenerated inventory, and every one of them has a key the
  shipped inventory does not contain at all, so they are new rows rather than flipped decisions;
- **1** row is typed only in the shipped inventory, and its key is absent from the regeneration;
- **0** rows flip at the same key. That zero is expected rather than lucky: the decision is a function
  of the name and the site, so one key cannot decide two ways. The change comes from the row set
  moving, not from the rule changing its mind.

The 129 are named in `typed-regen-only.tsv`, with a `key_in_shipped_inventory` column that reads `no`
for every row. They are also all inside the 656 rows the shipped table does not contain. We cannot
intersect them with your 910 no-match rows without your list; if you send it, we will do that here.

## What we are asking for

1. Run the decider at these pins and return your counts. If they differ from ours, say where.
2. Decide the `NAME_ONLY` rows: for each one, either the routed site exists at another line in this
   revision (name the site) or it is undecided at site level (say so). A name match alone is not a
   decision, which is your finding and now the rule here.
3. Do not widen the routed table by hand. If a name is missing, that is a finding about the generator
   and it comes back to us.

## Red arm, measured before the cut

Removing the `archive/gor/` normalisation drops typed rows from 135 to 0 and the self-check fails with
`SELFTEST_FAILED decide`. The matcher is decided by that rule and by the routed tables, not by
anything hand-written into the output.

Limits: a typed row is a routing claim at that call site, not runtime support. The tables are derived
from source text, not from a running product, so a name routed through an expression the pattern does
not match is absent rather than guessed.
