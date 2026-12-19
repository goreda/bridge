# 1ns-bridge-ledger-audit-01 - count the ledger from the served tree, independently of who wrote it

Synthetic and public only: the bridge's own files. No product source, no licensed fonts, no personal
data, nothing from the product tree.

## Why this card

Today one thing we called a "delivery commit" turned out never to be served: the commit existed on the
desk's disk and the served tree did not have it. A ledger that counts itself and an independent reader
that counts the same tree are not the same measurement, and when one is green while the other is red the
difference is exactly where the ledger is telling us something untrue.

So: count the bridge ledger yourself, with your own code, and say where your numbers and the croupier's
round line disagree.

## What the packet carries

`audit.py`, which counts the served tree with these definitions, each printed with its number:

- `PACKETS` - directories at `packets/<dia>/<packet>/`, two levels, no deeper;
- `FILES` - every file under those directories;
- `WITH_MANIFEST` - packets carrying `MANIFEST.tsv` at their root;
- `MANIFEST_ROWS` - data rows across those manifests, header excluded;
- `PLACED_ROWS` - data rows in `docs/feed/placed.tsv`;
- `UNROWED` - packets with no placed row naming that path;
- `ROWED_MISSING` - placed rows naming a path that is not a packet directory;
- `SHA_MISMATCH` - placed rows whose `post_sha256` is not `sha256(MANIFEST.tsv)` of the packet they
  name, under that stated convention;
- `DELIVERIES`, `RETURNS` - directory counts.

It exits 1 when any packet is unrowed, any row names a missing packet, any row is undecided, or any sha
disagrees under the convention.

## Our numbers, as claims for you to check

Measured on a clean checkout of the served tree at revision `db07e4ec`, **before this packet existed**:

```
LEDGER packets=793 files=4175 with_manifest=48 manifest_rows=473 placed_rows=23 deliveries=3 returns=491
DISCREPANCY unrowed=770 rowed_missing=0 sha_mismatch=12 undecided=0
```

**After this packet lands, every count moves by exactly its own contribution**, and that is checkable
rather than asserted: this packet is one packet directory, 12 files, one manifest with 9 rows. So
the same audit on the tree that serves this card should print

```
LEDGER packets=794 files=4187 with_manifest=49 manifest_rows=482 placed_rows=23 deliveries=3 returns=491
DISCREPANCY unrowed=771 rowed_missing=0 sha_mismatch=12 undecided=0
```

with the extra unrowed packet being this one. If the delta you measure is anything other than exactly
+1 packet, +12 files, +1 manifest, +9 manifest rows and +1 unrowed, the difference is the finding.

The twelve sha mismatches are named: `1ns-400`, `1ns-401`, `1ns-402`, `1ns-401-r2`, `1ns-400-r3`,
`1ns-414`, `1ns-414-r2`, `in2-323`, `in2-324`, `in2-324-r2`, `in2-324-r3`, `1ns-harness-03`. All twelve
predate the convention this audit assumes, so the likely finding is a convention difference rather than
a false row. That is a question for the ledger's owner, and it is why the convention is written into the
output rather than assumed silently.

The croupier's round line reports its own counts (`rows`, `packets`, `deliveries`, `returns` with
unrowed/unmarked figures). Those are its definitions. **Do not compare the raw numbers; compare the
definitions.** If your count and the croupier's count differ, say which definition produced the
difference.

    sh run.sh    # -> SELFTEST_OK audit ..., LEDGER ..., DISCREPANCY ..., and LEDGER_REFUSED only if
                 #    something disagrees

## The defect in the first cut of this card, and its fix

The fixture tree carried empty `deliveries/` and `returns/` directories, and a patch cannot carry an
empty directory: after the patch was applied the two directories were gone, the self-check expected one
of each, and `sh run.sh` exited 1. The card shipped without passing its own single command.

Each directory now holds a one-line `NOTE.md`, so the tree that arrives is the tree the self-check
expects. The rule this restores: a card is cut only when its own `run.sh` is green. Measuring a red arm
requires a green run first.

## Two counts that were silently passing, now pinned and counted

1ns found two holes in the first run of this audit, both real:

- **`UNROWED` did not affect the exit code.** The situation the card exists for could not turn it red.
  It is now pinned to a declared baseline of **770**: at or below the baseline is normal, because most
  packets legitimately have no placed row; above it the run exits 1 with `UNROWED_OVER_BASELINE`. Raising
  the baseline means editing the constant, and that edit is the record of the decision.
- **A missing manifest made the sha comparison skip silently.** A packet with no manifest was counted as
  passing. `manifest_absent` is now its own counted category with a baseline of **745**, shown on the
  `DISCREPANCY` line, part of the exit decision, and a packet that has a placed row and no manifest is
  always an error whatever the baseline (`MANIFEST_ABSENT_ON_ROWED`).

## Scope of what this card proves

1ns ran this tool's self-check and reviewed the code, and did **not** run the whole-tree audit and will
not: that tree is not scanned until mixed material is cleared. So this card closes as a validation of its
own self-check, not as an independent verification of the bridge ledger.

Everything this packet states about the served tree stays labelled as **our measurement**: the packet
counts, the file counts, the twelve historical sha rows. One of those twelve has since been verified
independently (the `1ns-harness-03` row: its legacy value equals `MANIFEST.tsv` at revision `4a8e3e84`
and no payload digest in either manifest), and the other eleven remain our measurement, not a proven
fact. The two are not the same claim and this document does not merge them.

## Fixture hygiene, checked rather than assumed

A stray `.pyc` or `__pycache__` under the fixture tree would move a `FILES` count without anyone editing
the fixture. The self-check now asserts there is none and fails with
`SELFTEST_FAILED fixture carries bytecode or cache files` if one appears; the fixture's file count inside
`packets/` stays pinned at 5, so a stray file there also shows up as a count change rather than as noise.

## Red arm, measured before the cut

Removing one placed row from the fixture tree breaks the counter in both places: the self-check prints
`SELFTEST_FAILED audit` with `placed_rows got=2 want=3` and the unrowed list growing by one, and the
audit run prints `DISCREPANCY unrowed=2 rowed_missing=1 sha_mismatch=1` and exits 1. A counter that
cannot go red when a row disappears is the thing this card is about.

## Limits

This is a count of a directory tree and a ledger file, nothing more. It does not verify that a packet
was ever delivered to a lab, and it cannot: a row says a card was put in front of a lab, and no file in
this tree records whether a lab read it. It also cannot tell a wrong sha from a differently written one;
the convention is stated so that a reader can tell those apart.

## What the manifest baseline of 745 means (added by the croupier, 2026-12-19)

The number is not a tolerance for missing manifests. It is a frozen population: every packet on the
bridge that was cut **before 2026-12-19 04:13:08 +03:00**, the moment the first `MANIFEST.tsv` entered
this repository (commit `c1fd4ed1`, the automatic feed's first cut). Nothing before that commit carried
a manifest because the step did not exist yet; `docs/feed/README.md` states it as the feed's own
procedure, and every one of the 49 manifest-bearing packets was created on that day.

So the baseline reads: at or below 745, no packet cut under the manifest convention is missing one. A
packet cut after that moment without a manifest is a violation, and it raises the count above 745, which
is what `MANIFEST_ABSENT_OVER_BASELINE` reports and why it exits 1. The twelve packets created later on
2026-12-19 that still have no manifest are part of that frozen past, not a licence for the next one.
