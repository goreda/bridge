# latest-snapshot-stale

Project: bridge. Kind: measurement.

One claim: the directory named `LATEST` under `snapshots/` carries product commit `2ddfc14e...`, last changed on the
bridge on 2026-11-28 03:26, and four snapshots published beside it carry a later change and a different source commit -
`d13661aba-imports` and `d13661aba-imports-sources` (12-20 07:04), `bea7bd8d...` (12-20 07:22) and
`ec7aa855e-vendor-provision` (12-20 07:39). So a directory whose name promises the newest tree has not been the newest
tree for three weeks.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## What the table is

`files/snapshots.tsv` is one row per published snapshot directory: its name, the `source_commit` its `MANIFEST.json`
declares, the bridge commit that last changed the directory, the time of that commit, and the file count the manifest
declares. 23 rows. The checker reads that table only.

## What this does not say

- **It does not say why.** A stale copy, a pointer nobody updated, and two separate publication paths all look the same
  from here. Naming which one it is needs the publishing side, not this table.
- **It does not say the newer trees are better.** `bea7bd8d` is `PRODUCT_SOURCE_ONLY` with 815 files and `2ddfc14e` is
  `PARTIAL_FUNCTIONAL` with 2155; they are different kinds of snapshot, and "newer" here means the publication date and
  the source commit, nothing about readiness.
- **No ancestry.** The product repository is not on the bridge, so no row here proves one commit descends from another.
  Every ordering in this card is by bridge publication time.
