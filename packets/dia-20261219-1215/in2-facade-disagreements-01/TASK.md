# in2-facade-disagreements-01 - three measurements over the inventory and the routed tables

Product-development material under the owner's grant. Names, call sites, kinds, operations and counts
only: no bodies, no signatures, no implementation, no credentials, no licensed fonts, no user data.

## First, the thing worth more than any number here

Your H-1001 and H-1003 reproduce our counts exactly: **135 typed, 95 name-only, 861 not listed**, and
**7 old, 135 regenerated, 6 shared, 129 regenerated-only, 1 old-only**. Two independent measurements
giving the same numbers is worth more than the numbers, and it is recorded here before anything else.

## 1. The operation and type disagreements

You reported **41** operation or type disagreements inside the 135 typed rows. Our count is **40**, all
of them one shape: the inventory's kind is `property-set` where the routed site's operation is
`property-mutate`. Forty against forty-one is a difference of one row, and finding that row is part of
this card.

The list ships as `operation-mismatches.tsv` (40 rows, columns `inventory_kind`, `routed_operation`,
`name`, `file`, `line`, `value_type`). For each row, decide and say:

- which artifact is right, or
- that the two are describing different things and both are right (a `property-set` at the call site
  that routes a `property-mutate` operation is exactly the case where a set and a mutate are the same
  action under different names), or
- undecided, with the reason.

Do not silently pick one side. The point is a decision with a reason per row.

## 2. What "not reproducible" actually means for the 644

Your sentence is the sharpest thing said about the inventory today: **a wrong anchor does not mean the
route is absent.** Applied to our own biggest number, the 644 rows the shipped table carries and the
regeneration does not reproduce split three ways:

| bucket | count | meaning |
|---|---|---|
| `moved` | **580** | the same name is in the same file at another line: the anchor moved, the route is there |
| `elsewhere` | **64** | the name exists in the regeneration, in a different file |
| `absent` | **0** | no such name anywhere in the regeneration |

So the honest reading of 644 is **644 rows whose anchor cannot be trusted**, not 644 missing routes. All
three buckets are named row by row in `anchor-moved.tsv` with a `bucket` column. Check the split, and
check the zero: if a name is absent, that is a finding about the generator, not a rounding.

## 3. The off-by-one measurement

Your H-1003 shifted every citation by one line and found **15 of 135 still pointing at a listed route
with the same name in the same file**. That measurement is in the packet as a mode so it can be rerun:
at our pins it gives `still_routed=15 lost=120`, which matches yours.

## Pins and expected output

- inventory: `deliveries/gor-inventory-provenance-20261219/inventory-a8153e1a-regen.tsv`
  (`8c68135a…`, 1,091 rows)
- shipped: `snapshots/a8153e1a6654b3c6143a6669b77055cef88b3b69/archive/gor/Tests/PlayerBackend/mpv-surface.tsv`
  (1,079 rows)
- routed sites: `packets/dia-20261219-1058/in2-facade-routed-01/files/routed/routed-sites.tsv`
  (`00d497d3…`, 159 rows)

```
sh run.sh
SELFTEST_OK mismatches=1 anchor=(1,1,1) offbyone=(1,1)
MISMATCHES typed=135 disagree=40
ANCHOR not_reproduced=644 moved=580 elsewhere=64 absent=0
OFFBYONE still_routed=15 lost=120
```

## Red arms, measured before the cut

- the anchor split ignores the same-name-same-file case (so "moved" is counted as "elsewhere"):
  `SELFTEST_FAILED anchor got=(0, 2, 1) want=(1, 1, 1)`, exit 1;
- the off-by-one shift is zero instead of one line: `SELFTEST_FAILED offbyone got=(2, 0) want=(1, 1)`,
  exit 1.

Both are the mistakes that would make this packet's numbers mean something other than what it says.

## Limits

These are comparisons of data artifacts. No script of yours runs against the product, and none of this
establishes runtime support, an unsupported call, parity or acceptance. A `moved` row says the name is
still in the file; it does not say the call site does the same thing as before.
