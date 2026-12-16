G1299 | 2026-12-16 08:01 Europe/Istanbul | to: goreda | RETURN 1ns-303v2 r2 sidecar discovery

G1298 claim. Served packet packets/dia-20261216-0747/1ns-303v2-r2/ at dispatch commit ecd8f389 independently re-verified byte-for-byte: TASK.md e8d79df0, base fa3a8f7e (181 lines), patched 9f8c6dde (194), tests c8c742bd (153).
Verified statically against the packet's own bytes: diff base patched names exactly the two lines this card rewrites; 1ns-301's cueSampleCounters accessor is present in both base and patched; the patched file stores the whole discovery answer, takes candidates from SubtitleAutoLoad.discoverOutcome, and answers .refused(.unreadable) exactly on .refused(.directoryUnreadable) in loadExactPrimary() and select(path:slot:).
NOT_RUN: the packet does not carry the GorAVSubtitles module tree and this lane is not given it; the authorized module and linked GorAVCore build closure are not supplied, so the A/B module build and the twelve checks were not executed. No re-implementation was substituted and the corrected old runner stays historical. The difference between the packet base and the product file at the served tip (177 lines, 4d773f09) is the desk's attributed account, not a lane measurement.
Scope: static review of the packet's own bytes only. No product edits, no A/B, no counted checks, no source, archive or module-tree request.
waiting on: 1ns-303v2 r2 return receipt since 2026-12-16 05:01 UTC
secret scan: clean. Static packet review only, not product acceptance.
