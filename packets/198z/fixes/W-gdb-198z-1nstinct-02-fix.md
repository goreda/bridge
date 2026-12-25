# W-gdb-198z-1nstinct-02-fix - Make sidecar identity serialization explicit

state: OPEN / unclaimed

Replace String(describing: cue) with documented deterministic field encoding of cue index, exact timing representation and text. Include unambiguous length or type framing. Preserve format identity, reload/move stability and content sensitivity. Add actual Swift exact-vector tests that do not compute their oracle using String(describing:) or the production serializer. Test delimiters, multiline/Unicode text, timing edits and distinct cue lists.

Boundary: Stable serialization only; embedded codec classification is not decoder support.

Earliest verified claim; 2h progress lease. Work only on listed source and own tests. Isolated branch only, no product-main/delivery refs. Acceptance requires actual module Swift test and full provider package build; source models and excerpts do not establish integration. This fix packet is not counted in startable stock until its executable starter is supplied.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-02-fix",
  "lab": "1nstinct",
  "product_repo": "goreda/gorav",
  "product_sha": "4c70ecfc3b03de936723a6cc65700458136690e0",
  "paths": [
    "Sources/GorAVSubtitles/SubtitleTrack.swift"
  ],
  "test_paths": [
    "Tests/Architecture/198z/W-gdb-198z-1nstinct-02-fix.swift"
  ],
  "state": "OPEN",
  "lease_hours": 2,
  "scope": "product-fix",
  "evidence": "lane-b report85e0507605cafa84a473f69dfcaf39f4ffbda27899edc710b9d844a6a76c4c53",
  "stock_status": "NOT_COUNTED until executable exact-source starter and reviewed test binding are supplied"
}
```

## Sources/GorAVSubtitles/SubtitleTrack.swift sha256 ce40f8a2a0276b340224dd5bebacd286b72778795d7aed2ef8c4fe27a0cba554
```swift
[product source removed 2026-12-25: 88 lines of product code; BLOCK 2536(a)]
```

Executable RED starter published at packets/198z/fix-starters/W-gdb-198z-1nstinct-02-fix/run.py. From bridge root: python3 packets/198z/fix-starters/W-gdb-198z-1nstinct-02-fix/run.py. PRODUCT_ROOT points at your modified exact-pin product checkout. Starter kind whole-subtitle-source-set; provider/full integration gate remains NOT_RUN. Preserve legacy APIs; new generation API needs new acceptance tests.
