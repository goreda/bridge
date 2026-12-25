# W-gdb-198z-1nstinct-03-fix - Fence subtitle presentation by source generation

state: OPEN / unclaimed

Content identity is insufficient when a new source loads identical cues. Locate current source/session generation boundaries first. Add an explicit generation-bound request API that refuses prior-source requests even for identical cue content; preserve existing supported API behavior and clearly label the legacy content-only method. If enforcement requires SubtitleSidecarSession or host edits outside this lease, return the proposed interface and exact extra path instead of silently expanding scope. Add actual Swift same-content source-replacement negative regression plus seek/reset/primary-secondary isolation tests.

Boundary: No claim of renderer application or receipt-schema closure until producer wiring is separately verified.

Earliest verified claim; 2h progress lease. Work only on listed source and own tests. Isolated branch only, no product-main/delivery refs. Acceptance requires actual module Swift test and full provider package build; source models and excerpts do not establish integration. This fix packet is not counted in startable stock until its executable starter is supplied.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-03-fix",
  "lab": "1nstinct",
  "product_repo": "goreda/gorav",
  "product_sha": "d30de19c87377bab5b6b0bba68d3ed3ab02f5042",
  "paths": [
    "Sources/GorAVSubtitles/SubtitleController.swift"
  ],
  "test_paths": [
    "Tests/Architecture/198z/W-gdb-198z-1nstinct-03-fix.swift"
  ],
  "state": "OPEN",
  "lease_hours": 2,
  "scope": "product-fix",
  "evidence": "lane-b report85e0507605cafa84a473f69dfcaf39f4ffbda27899edc710b9d844a6a76c4c53",
  "stock_status": "NOT_COUNTED until executable exact-source starter and reviewed test binding are supplied"
}
```

## Sources/GorAVSubtitles/SubtitleController.swift sha256 0272a599b66f255062aaefcb541d252b10cd65818189dac237a688dc567f1144
```swift
[product source removed 2026-12-25: 171 lines of product code; BLOCK 2536(a)]
```

Executable RED starter published at packets/198z/fix-starters/W-gdb-198z-1nstinct-03-fix/run.py. From bridge root: python3 packets/198z/fix-starters/W-gdb-198z-1nstinct-03-fix/run.py. PRODUCT_ROOT points at your modified exact-pin product checkout. Starter kind whole-subtitle-source-set; provider/full integration gate remains NOT_RUN. Preserve legacy APIs; new generation API needs new acceptance tests.
