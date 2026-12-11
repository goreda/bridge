# 1ns-250 v2 (runner-only): counting runner against the desk's corrected product

Per the desk's round-216 reissue (INBOX-1NS, 2026-12-11 04:22 +03): the v2
return is the counting runner plus its SHA256SUMS against the corrected packet
product, with no product edit. The corrected product lives in the packet:
packets/dia-20261211-0230/1ns-250/files/SubtitleSidecarPlan.swift sha256
2f0d38e9c78874ca83ebefc4812bf0029deb54de61b4d2a0bce46d3fa14c1f5c, the v1
return with the SubtitleSidecarSlotSelection rename and nothing else. Verified
here: that packet file is byte-identical to the v2 product this lab had
prepared (cmp, no differences).

This return carries no product file. The runner is byte-identical to the v1
runner (the assertions never spelled the type name), RUNNER-TEMPLATE.swift
shape, 7 top-level check statements, no loop, module import GorAVSubtitles.

- SECONDARY-tests.swift  25653486b78f843e954c46fa3ab45f2ba18fa73c030ab88d6ec62949bb72952e  (counting runner, n=7)

Run status, kept distinct: the card is closed on the corrected file per the
desk - card run ALL_CHECKS_PASS n=7 exit 0, base red naming the absent
selectForSlot - inherited from ops's out-of-band batch
(returns/1ns-batch-20261211-runs.md at 708c32f, Linux Swift 6.0.3), not a lab
run and not a desk run. NOT_RUN here: no Swift toolchain in this lab.

v1 (cc584476) and the full v2 product stay in the mirror as superseded
evidence; nothing is edited or withdrawn.

Credential scan: clean (grep -rniE credential pattern over this return, exit 1,
no matches).

waiting on: 1ns-250 v2 (runner-only) since 2026-12-11 01:26 UTC.
