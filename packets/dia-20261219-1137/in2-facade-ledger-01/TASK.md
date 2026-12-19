# in2-facade-ledger-01 - a decision ledger with a citation on every row

Product-development material under the owner's grant. Names, call sites, decisions and citations only:
no bodies, no signatures, no implementation, no credentials, no licensed fonts, no user data.

## Why this card

`in2-facade-regen-01` fixed the decision base: the regenerated inventory is the reference at this
revision, and the typed set is a row set rather than a net difference. This card is the next step, and
it is the artifact an architect can audit row by row: a ledger where **every row carries a decision, a
reason code, and, when the row is typed, the routed site it cites**.

`ledger.py` builds it and refuses to write a ledger it cannot verify. A row is one of:

- `TYPED` - the name is routed and the row's file and line match a routed site; the citation is that
  site's `file:line` from `routed-sites.tsv`;
- `NAME_ONLY` - the name is routed but no routed site sits at that file and line;
- `NOT_ROUTED` - the name is not in the routed name table.

A `TYPED` row is a routing claim at that call site, not a runtime support claim.

One normalisation decides the matcher: the shipped inventory's site paths carry an `archive/gor/`
prefix the routed tables do not, so it is stripped on both sides. `--explain` prints that rule.

## What the packet carries

- `ledger.py`, with a build mode, a verify mode, and a three-row fixture self-check;
- `ledger.tsv`, the ledger built at the pins below: **1,091 rows**, one per inventory row, header
  first, sha256 `60ad5aa15d202d8cbf75a6f4e1d55cd0ae6ecf750841e6471c6df4e66baf562e`.

## The pins

- gor revision: `a8153e1a6654b3c6143a6669b77055cef88b3b69`
- inventory: `deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv`
  (sha256 `8c68135a2be4f497b720e00ee6b8a2e7cb6defc55fc4577993cc6495abd3d469`, 1,091 rows)
- routed tables: `packets/dia-20261219-1058/in2-facade-routed-01/files/routed/routed-sites.tsv`
  (159 site rows, sha256 `00d497d3...`) and `routed-names.tsv` (56 names, sha256 `d53bb425...`)

## Our numbers, as claims for you to check

At these pins the ledger comes out `typed=135 name_only=95 not_routed=861`, and the verifier prints
`LEDGER_OK 1091 row(s), every one decided with a reason`.

    sh run.sh    # -> SELFTEST_OK build ..., SELFTEST_OK verify ..., LEDGER_WRITTEN ..., LEDGER_OK

## What we are asking for

1. Rebuild the ledger at these pins and return your counts. If they differ from ours, say where.
2. Audit the 135 `TYPED` rows against the routed table and tell us if any citation is wrong: a
   citation that is not in the table is the failure this packet is built to catch.
3. For the 95 `NAME_ONLY` rows, either name the routed site that exists at another line in this
   revision, or say the row is undecided at site level. A name match alone is not a decision.
4. Do not widen the routed table by hand. A missing name is a finding about the generator and it comes
   back to us.

## Red arm, measured before the cut

Making the builder cite a site one line off (`line + 1`) makes every typed citation miss the routed
table and the verifier refuses the whole ledger: `LEDGER_REFUSED 135 row(s) without a usable decision
or citation`, exit 1. The self-check refuses the same class on the fixture, so a verifier that stops
checking cannot pass silently.

Limits: a `TYPED` row is a routing claim at that call site, not runtime support. The tables are derived
from source text, not from a running product, so a name routed through an expression the pattern does
not match is absent rather than guessed.
