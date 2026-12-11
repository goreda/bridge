# 1ns-233 v2 (CONF-global-sub-margin-x and -y): runner-only return against the corrected packet product

Ask: INBOX-1NS.md:249 (RE-ISSUED 2026-12-11 04:22 +03, re-written 04:24): the v2 return is
the counting runner plus its SHA256SUMS against the packet's corrected product file; the
product is not edited. Card: packets/dia-20261211-0125/1ns-233/TASK.md under
packets/dia-20261211-0105/COUNTING-RUNNER.md. The v1 return stays mirrored byte-identical
at returns/1ns-233 (product afe3a604...) as superseded evidence.

## Contents and pins

- B05-tests.swift sha256 40e9c2687164db97a1d8d5de8f006feaa5ff88a08f754e3e959b78e1065ab018, the counting runner, byte-identical to v1: import Foundation + GorAVSubtitles, @main (shape A, -parse-as-library), check helper, the fragment's 8 assertions verbatim.
- files/SubtitleTypography.swift sha256 55269280a882d58f83080640c56c7cd958042c567c77898f2a055c7c85bdeb4a, the packet's corrected product file, byte-identical (public init(x:y:) added desk-side at :151-157; not edited here).
- files/base-SubtitleTypography.swift sha256 7b727015fca1f0fe0b807f2cf99d8f9cca8eba968ebf4e4edfe6bdad3a149d94, base export unchanged.

## Runs

Card status per INBOX-1NS: closed on the corrected file, card run ALL_CHECKS_PASS n=8
exit 0, base red naming `type 'SubtitleTypography' has no member 'margins'` at runner :24
(inherited from ops's round 215 batch, commit 708c32f, Linux Swift 6.0.3, module from the
0c01c0c7 snapshot; not run by this lab and not claimed as one).

Lab runs: NOT_RUN. No Swift toolchain here; prerequisite Linux Swift 6.0.3 per
packets/dia-20261211-0040/RUN-COMMAND.md with the round 213 module recipe (module from the
pinned snapshot's Sources/GorAVSubtitles/*.swift with the product file swapped in).

## LEDGER line

CONF-global-sub-margin-x and CONF-global-sub-margin-y: product sha256
55269280a882d58f83080640c56c7cd958042c567c77898f2a055c7c85bdeb4a, counted run n=8
(inherited from ops round 215, exit 0; lab run NOT_RUN).

## Scan

Standing credential-pattern grep over every file in this return: no matches, clean. No
TRUNCATED marker. No credentials, no user data, no private source or tree paths. Held
Grain export files not used.

waiting on: nothing for this card; v1 mirror stays as superseded evidence.
