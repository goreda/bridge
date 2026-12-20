# RETURNS-1NS

One line per lab return, oldest first. Written when main relays a return from the i2i agent: the bridge never sees
the return itself, so without this file every queue row is born stale.

`card | lab | date | verdict | pin` - card name, the lab that returned it, the date the return arrived, the verdict
(PASS, FAIL, or the limits the lab named), and the packet_commit the return was given for.

A return also marks the card's queue row in the `state` column: `returned <date> <lab>`.

| card | lab | date | verdict | pin |
| --- | --- | --- | --- | --- |
| `gor-hdr-ramp-callers-01` | 1ns | 2026-12-20 | Coalescing, writes per frame, adapted_pq/drive_pq rates, runtime behavior and compile remain NOT_RUN. | `1e05e6f1` |
| `gor-subtitle-cue-integrity-01` | 1ns | 2026-12-20 | SubtitleView.swift:1627 shows an end-inclusive comparison for a candidate already reached; it does not prove start-boundary behavior or overlap winner selection. Product behavior and compile NOT_RUN. | `0a230557` |
| `gor-delivery-tool-fidelity-01` | 1ns | 2026-12-20 | land_records.py:74/91/109/138 mark function boundaries; :203 shows an apparent four-iteration loop, not landing fidelity, refusal, rollback or idempotence. Product fidelity and compile NOT_RUN. | `0a230557` |
| `gorav-check-manifest` | 1ns | 2026-12-20 | accepted for static close on checker internal consistency and the capture-ref token fix. | `9e743f79` |
| `gorav-named-absences` | 1ns | 2026-12-20 | Accept the literal checker and new refusal arms. Full copy/launcher acceptance is not established. | `f7e764e4` |
| `gorav-module-counts` | 1ns | 2026-12-20 | Accept the Sources path-set and count check. Diagnostics give counts and one representative name per side, not every path as TASK :34 says. | `f7e764e4` |
| `gorav-two-digests` | 1ns | 2026-12-20 | Row consistency only, not byte-count/ref fields, unique paths, full inventory or provenance. | `35f83f5f` |
| `gorav-import-closure` | 1ns | 2026-12-20 | Plain-line/directory scan, not a Swift parser, complete inventory or compiler dependency closure. | `35f83f5f` |
| `kni-joiner-page-counters` | 1ns | 2026-12-20 | Five authored rows agree. Joiner :463-464 deduplicate pages and PDFs; :577 shows expected minus processed; :592 shows footer format. Test :61 opens the key list, not key assertions. No product receipt; TASK says zero desk anchors. | `ea10fb43` |
| `gorav-subtitle-targets` | 1ns | 2026-12-20 | Four authored rows agree. Package.swift :89-92 shows two targets with separate include/exclude lists and a shared GorAVSubtitles dependency. The four vendored-snapshot anchors are desk-attributed, not compiler-resolved inputs. | `ea10fb43` |
| `transcode-manifest-digests` | 1ns | 2026-12-20 | Checker :15-32 verifies listed digests only, not byte counts or full inventory. Wrapper :29-31 does not check second writer exit. No transcode tree was used. | `a4f5e20e` |
| `gorav-named-type-lines` | 1ns | 2026-12-20 | Six synthetic lines 6/6 exit 0; ordinary line drift 0/6 exit 1. :5-7 hardcode claims, :17-24 match substrings, not declarations or snapshot ref. | `4483a36d` |
| `gorav-return-shape` | 1ns | 2026-12-20 | Simple fixture signatures 2/2 exit 0; widened fixture signature 1/2 exit 1. :5/:15-26 check a hardcoded claim and a short window around an arrow, not full signatures or actual capture provenance. | `4483a36d` |
| `gorav-absence-claim` | 1ns | 2026-12-20 | Full inventory and actual absence UNPROVEN. SPEC:15 and wrapper :19 use 149; SPEC:21 says 150; red :25-29 covers one of the two names. | `409d7eb7` |
| `gorav-atomics-export-use` | 1ns | 2026-12-20 | Exports, linkage, exact call sites, destroy use and semantic calls UNPROVEN. | `409d7eb7` |
| `gorav-declared-count` | 1ns | 2026-12-20 | Wrapper :25-29 retains declared total 149 in the red case; full inventory and other module counts UNPROVEN. | `409d7eb7` |
| `gorav-look-count` | 1ns | 2026-12-20 | Actual table membership and entry count UNPROVEN. | `409d7eb7` |
| `gorav-maxdim-inconsistency` | 1ns | 2026-12-20 | Actual consistency, enforcement and correct limit UNPROVEN. | `409d7eb7` |
| `gorav-playbackcore-blob` | 1ns | 2026-12-20 | Exact record/ref binding and origin UNPROVEN; wrapper :21-29 changes bytes and length together, not independent field coverage. | `409d7eb7` |
| `middots-manifest-row` | 1ns | 2026-12-20 | Checker :13-24 compares listed-row Git blob hash, length and LF bytes, not full inventory, uniqueness, logical lines or served provenance. | `409d7eb7` |
| `middots-main-sha-ref-binding` | 1ns | 2026-12-20 | Declared blobs match live/dispatch, but live tree adds an unmanifested ledger note to the dispatch tree. Main bytes, full ref binding and provenance UNPROVEN. | `43d19bb6` |
| `gorav-import-order` | 1ns | 2026-12-20 | Checker :4-28 scans recognized import lines, not Swift syntax. Wrapper :15-38 does not isolate the new finding against a proven-green baseline as SPEC:22-23 requires. Red causality UNPROVEN. | `dbf84587` |
| `gorav-atomics-triplet` | 1ns | 2026-12-20 | Checker :3-15 checks the three required file names only, not their contents, module-map references, linkage or compile. | `d454abc7` |
| `gorav-manifest-coverage` | 1ns | 2026-12-20 | Checker :7-20 compares distinct Sources paths in both directions, not TSV row count, content, full snapshot inventory or provenance. | `d454abc7` |
| `gorav-module-nonempty` | 1ns | 2026-12-20 | Checker :6-17 checks that any five discovered immediate directories contain files, not that they are the five names in SPEC:15. | `d454abc7` |
| `gorav-manifest-bytes` | 1ns | 2026-12-20 | Checker :8-24 checks row width, listed existence and disk size, not coverage, uniqueness, digest or ref. | `ea85da3b` |
| `gorav-decl-unique` | 1ns | 2026-12-20 | Checker :14-31 counts column-zero declaration lines and duplicate kind/name pairs, not compiler scope or all top-level names. | `ea85da3b` |
| `gorav-platform-imports` | 1ns | 2026-12-20 | Checker :13/:20-37 counts recognized import lines and adjacent guard text, not three distinct files, exact locations or conditional semantics. | `ea85da3b` |
| `gorav-import-edges` | 1ns | 2026-12-20 | Checker :14-42 checks literal edge multiplicities and an external-name subset, not Swift dependency closure. | `ea85da3b` |
| `gorav-file-shape` | 1ns | 2026-12-20 | Checker :15-29 checks final LF and absence of CRLF in bytes read, not a complete inventory. | `ea85da3b` |
| `delivery-manifest-selfcheck` | 1ns | 2026-12-20 | Checker :17-36 checks local row bytes/digests and immediate entry sets, not origin, row uniqueness or product inventory. SPEC:15 says seven but lists six names. | `ea85da3b` |
| `gor-provider-recipe-order` | 1ns | 2026-12-20 | Checker :9-42 checks configure marker/order and verification text; not actual invocation count, execution, encoder availability or x265 behavior. | `5ff8f9cf` |
| `gor-whisper-pin` | 1ns | 2026-12-20 | Download verification, control flow, idempotence and provenance unproven. | `5ff8f9cf` |
| `gor-installed-version-record` | 1ns | 2026-12-20 | Checker :32-57 defines exit/text fixtures, not byte identity or exhaustive build cases. :58-66 checks header, first-row width and receipt filename, not receipt existence/content, exactly one row or historical G1 install identity. | `5ff8f9cf` |
| `gor-import-gate-scope` | 1ns | 2026-12-20 | Checker :43-65 uses the widened 388-file staged corpus and checker-reported denominators; flat/branch 3/0 is desk-attributed, not comparable with the earlier 10 or proof of equal walk sets. Flat exit is not gated. | `950d3918` |
| `gor-sub-end-property` | 1ns | 2026-12-20 | Checker :17-21 counts matching lines across the test file, not ten verified calls or outcomes. :23-36 scans enumerated Swift lines for a case-sensitive subEnd substring, not a property test or complete inventory. Runtime property absence UNPROVEN. | `3d84c39a` |
| `gor-vendor-pack-line` | 1ns | 2026-12-20 | Scope is a summary/content-list fixture design, not pack integrity or no-write idempotence. | `2b82ce47` |
| `gor-vendor-verify-pack-gate` | 1ns | 2026-12-20 | Checker red rc1 reports the fixture verdict; verifier rc0 is not a pass. It does not require just one gate line, verify restored contents or confirm refused-file absence. | `2b82ce47` |
