# in2-facade-regen-01 - decide the ledger on the regenerated inventory, at the same revision

Product-development material under the owner's grant. Names, call sites and decisions only: no
bodies, no signatures, no implementation, no credentials, no licensed fonts, no user data.

## Why this card exists

Your H-0999 found the shape of the problem: of 1,091 rows in the regenerated inventory, 94 agree with
the typed-site table and 997 are undecided. That is the right answer for two artifacts built on
different line references. This card is the decision pass, run on the inventory that reproduces at the
revision both artifacts name.

The shipped 1,079-row table cannot be reproduced by the generator that ships with it: at
`a8153e1a` that generator's Swift globs match zero files. With both globs recursive it produces
1,091 rows, byte-identical across two runs. The regeneration is the reference for new work; the old
table is evidence of a provenance problem, not a target to match.

## What the packet carries

`decide_regen.py`, and nothing else in the way of logic:

- `TYPED` - the name is routed, and the row's file and line match a routed site for that name;
- `NAME_ONLY` - the name is routed, but no routed site matches that file and line;
- `NOT_ROUTED` - the name is not in the routed name table.

`--explain` prints the one normalisation the matcher applies: the shipped inventory's site paths
carry an `archive/gor/` prefix that the routed tables do not, so it is stripped on both sides before
matching. That rule is the whole difference between a typed row and a name-only row.

The packet also carries a three-row fixture and a self-check, so the decider is verified before it is
pointed at anything real:

    sh run.sh    # -> SELFTEST_OK decide ..., SELFTEST_OK compare ..., then the two real runs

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

Read that third line as the finding: 128 rows become typed when the inventory is regenerated at the
same revision, and 86 of the 460 shared `(kind, name, file)` groups change their typed-row count. The
shipped table's line references point at the wrong lines, so a site-level join fails on it and
succeeds on the regeneration. If your numbers differ from these, the difference is the finding.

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
