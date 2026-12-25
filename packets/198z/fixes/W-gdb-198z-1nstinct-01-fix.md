# W-gdb-198z-1nstinct-01-fix - Reject ambiguous audio identity tuples

state: OPEN / unclaimed

Replace delimiter-only tuple serialization in stableStreamID with an explicit unambiguous encoding, including nil versus empty optional fields. Preserve public callers. Add actual Swift collision regressions for codec/language/title containing pipes, empty strings, nil and Unicode. IDs must remain deterministic across processes for unchanged tuples; do not claim cryptographic collision resistance. Existing FNV hash may remain if framing is unambiguous.

Boundary: Audio inventory ID only; no decoder switching or host edits.

Earliest verified claim; 2h progress lease. Work only on listed source and own tests. Isolated branch only, no product-main/delivery refs. Acceptance requires actual module Swift test and full provider package build; source models and excerpts do not establish integration. This fix packet is not counted in startable stock until its executable starter is supplied.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-01-fix",
  "lab": "1nstinct",
  "product_repo": "goreda/gorav",
  "product_sha": "2cdc620c77d2822c5ded1b4ada1f5b0c7c60b3ed",
  "paths": [
    "Sources/GorAVFFmpegAdapter/MediaInventory.swift"
  ],
  "test_paths": [
    "Tests/Architecture/198z/W-gdb-198z-1nstinct-01-fix.swift"
  ],
  "state": "OPEN",
  "lease_hours": 2,
  "scope": "product-fix",
  "evidence": "lane-b report85e0507605cafa84a473f69dfcaf39f4ffbda27899edc710b9d844a6a76c4c53",
  "stock_status": "NOT_COUNTED until executable exact-source starter and reviewed test binding are supplied"
}
```

## Sources/GorAVFFmpegAdapter/MediaInventory.swift sha256 0dcc9f13ee805361ca3de292ddd36cab2bc0163d4cbdf8a8c0cb2717a5feee35
[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

Executable RED starter published at packets/198z/fix-starters/W-gdb-198z-1nstinct-01-fix/run.py. From bridge root: python3 packets/198z/fix-starters/W-gdb-198z-1nstinct-01-fix/run.py. PRODUCT_ROOT points at your modified exact-pin product checkout. Starter kind exact-source-isolated; provider/full integration gate remains NOT_RUN. Preserve legacy APIs; new generation API needs new acceptance tests.

Lane-b Linux TEST update: report99db8f1b795b7c395feb8179cbd36d1f53f775094f00d28a26ca6ab7771d460b builds the full exact7.1 provider and actual GorAVFFmpegAdapter module. Provider regression compiles; runtime exit1 confirms both tuple-delimiter and nil-versus-empty collisions, same-tuple determinism passes. This supersedes the earlier provider NOT_RUN for baseline reproduction only, not fixed-source acceptance. Original isolated starter provenance remains unchanged.
