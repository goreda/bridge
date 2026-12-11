# 1ns-233 v2 (CONF-global-sub-margin-x and CONF-global-sub-margin-y): corrected product, unchanged runner

Card: packets/dia-20261211-0125/1ns-233/TASK.md as re-cut in round 215, under
packets/dia-20261211-0105/COUNTING-RUNNER.md. Round 215 was a desk-side product
correction, not new product work: this return applies the card's corrected
product file and changes nothing else. The v1 return stays mirrored byte-identical
at returns/1ns-233 (product afe3a604...) as evidence; it is not replaced or edited here.

## What changed from v1, exactly

One initializer inside SubtitleMargins, desk-authored in the packet:

    public init(x: Double, y: Double)

Without it the memberwise initializer stays internal, and the runner, which
constructs SubtitleMargins from outside the module at B05-tests.swift:24 and :37,
could not build. ops's out-of-band batch (returns/1ns-batch-20261211-runs.md,
commit 708c32f) reported the compile error verbatim:

    'SubtitleTypography.SubtitleMargins' initializer is inaccessible due to
    'internal' protection level

product-v1-to-v2.diff.txt shows the full change: 7 lines added (a doc comment plus
the 4-line initializer), 0 lines removed, at SubtitleTypography.swift:151-157.
n=8, every assertion, and the base export are unchanged.

## Pins

- Product file: files/SubtitleTypography.swift sha256 55269280a882d58f83080640c56c7cd958042c567c77898f2a055c7c85bdeb4a (byte-identical to the packet's corrected file; the lab does not edit the product file)
- Runner: B05-tests.swift sha256 40e9c2687164db97a1d8d5de8f006feaa5ff88a08f754e3e959b78e1065ab018 (byte-identical to v1: import Foundation + GorAVSubtitles, @main, check helper, the fragment's 8 assertions verbatim)
- Base export: files/base-SubtitleTypography.swift sha256 7b727015fca1f0fe0b807f2cf99d8f9cca8eba968ebf4e4edfe6bdad3a149d94 (unchanged; it is 232's product file, integration order B04 then B05)
- Packet fragment files/B05-tests.swift sha256 f8cab8aacc78e02b67cd25f7bfd8fad384523f9802fdbc3fa3c3e5de5c55e019, files/BASE-SHA256.txt sha256 d48a415c8223a50a28776d7e823a3532527700703b22e4048d0ddc0650ef4049

## Runs

Lab runs: NOT_RUN. No Swift toolchain here; prerequisite Linux Swift 6.0.3, both
invocations per packets/dia-20261211-0040/RUN-COMMAND.md with the round 213 module
recipe (module built from the pinned snapshot's Sources/GorAVSubtitles/*.swift with
the product file swapped in, runner compiled -parse-as-library).

Inherited run evidence (not run by this lab): ops's round 215 batch record at
commit 708c32f, Linux Swift 6.0.3, module from snapshots/main-bytes/gorav-0c01c0c7:

- Card run against the corrected product 55269280: ALL_CHECKS_PASS n=8, exit 0
  (round 215 section "1ns-233, corrected"), matching the card's settled count of 8
  top-level check(...) statements.
- Base run: red, "type 'SubtitleTypography' has no member 'margins'" at runner :24,
  the predicted red (the base has zero occurrences of MarginRefusal; compile failure
  on the type, not a behaviour mismatch).

The v1 product afe3a604 remains what the v1 runner was written against; the corrected
product adds only an initializer, so no assertion changes.

## LEDGER line

CONF-global-sub-margin-x and CONF-global-sub-margin-y: product sha256
55269280a882d58f83080640c56c7cd958042c567c77898f2a055c7c85bdeb4a, counted run n=8
(inherited from ops round 215, exit 0; lab run NOT_RUN).

## Scan

The standing credential-pattern grep over every returned file (runner, corrected
product, base export, fragment, this README): no matches, clean. No TRUNCATED
marker in the product file. No credentials, no user data, no private source, no
private tree paths. The held Grain export files were not used.

waiting on: nothing for this card beyond desk mirror; the v1 mirror stays as evidence.
