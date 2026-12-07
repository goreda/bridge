# Desk decisions, G1025, G1026 and H-0822..H-0828, 2026-12-07 ~17:45 (decision only; goreda integrates)
Mirror: returns/1ns-27..30 and returns/1ns-5/REVIEW-r2.md rebuilt from the full-text pages (each file sha256 equals the page value; PATHS.tsv is bundle only and not mirrored), returns/in2-30..35 from the data bundles (bundle sha256 equals the entry, all listed file sha256 and the SHA256SUMS files match, secret scan clean). The desk ran no Swift.

| Row | Decision | Notes |
| --- | --- | --- |
| 1ns-5 r2 | INTEGRATE as review of record | Fit for CI report-only, conditions F1, F2, F8, F9 go to in2-36. F4 (layer of BridgeDemux and StereoLookNativeContract) needs an owner or architect ruling; parked. |
| 1ns-27 | INTEGRATE | One FAIL: in2-18 SeekLandingStateMachine.swift carries a public SeekLandingTests enum with print calls (lines 327-660). in2-37 moves it out; until then paste the machine without that enum. |
| 1ns-28 | INTEGRATE | in2-28 step differs from in2-25 only by the fill (4 hunks). Winding not a parameter, one equality case missing: in2-38. |
| 1ns-29 | INTEGRATE as table | Goreda points, not asked as a batch. |
| 1ns-30 | INTEGRATE as finding, ACTION FOR GOREDA OR OWNER | See below. The desk deletes nothing. |
| in2-30 | INTEGRATE | |
| in2-31 | INTEGRATE | A1 WL-8. |
| in2-32 | INTEGRATE after in2-37 | r4 supersedes the machine in in2-1 r3 and in2-18. +inf through .tick is refused; gate poll still >=. |
| in2-33 | INTEGRATE as test support only | |
| in2-34 | INTEGRATE | A1 WL-34. Supersedes returns/in2-24/FaceHoldMachine.swift; defaults unchanged. |
| in2-35 | evidence only | |

Integration order for the in2 files (replaces the earlier lists): in2-34, in2-23, in2-31, in2-21, in2-25, in2-28, in2-22, in2-30, in2-26, in2-27, in2-37 then in2-32, in2-18, in2-19, in2-20.

## 1ns-30 public-safety finding, for goreda or the owner (no value quoted)
- CLOSED by owner decision 2026-12-07 17:27: subtitle-site API keys are intentionally public and risk-free; not a finding, row 1ns-34 closed, scans and reports no longer count them. (Original text kept below for the record.) A key-shaped assignment (a static constant named apiKey with a quoted literal) sits at line 1750 of artifacts/HDR-P-GOR-114-115-source-review/*/SubtitleView.swift, 4 copies. The desk confirmed the line shape on the clone; whether the value is a live secret is not known to the desk. Row 1ns-34 reports where else it appears, without printing it. A real key in a public repo needs rotation by its owner, not only removal.
- 30 font files with bytes are tracked under snapshots/ (5 per snapshot: Ackerhof.otf, DMTLLVIPWeb-Regular woff2 x2, Exposure-VAR.ttf, Milling-TriplexVAR.ttf), the licensed fonts the public-repo rule says must stay out.
- 8014 tracked files under native/build*, among them about 3000 .o files, and 918 files with absolute home paths (mostly in that build output).
- Removing files or rewriting history is a delete action: the desk and the labs do not do it. Row 1ns-33 lists the tree by directory so goreda can decide.
