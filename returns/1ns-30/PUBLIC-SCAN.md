# 1ns-30 PUBLIC-SCAN (public-safety scan of the bridge tree)

Lab: 1ns. Repo: https://github.com/goreda/bridge.git at 353ccbba3c9a7422b93b030c20f5d7ade13004e5. Base named by the row: gor delivery tip ffb1ee73.
Labels: every claim below is EXECUTED on Linux (read-only scan of a fresh clone, python3 regex plus byte check, no product code run) unless it says NOT_RUN. No matching text is printed anywhere. Full path list: PATHS.tsv (path, category).

## Scope
- Tracked files in the clone: 25834. Under snapshots/: 14792, excluded (no path outside snapshots/ names a snapshot file for this scan).
- Tracked files outside snapshots/: 11042. Of these 9 are on the hold list and were NOT opened (listed by path and category only). 11033 files were opened and scanned.
- returns/ and packets/ were scanned (the parent instruction excluded only snapshots/; the row text also mentions returns/ and packets/. If the desk wants those two excluded, filter PATHS.tsv by prefix).
- Hold list rule applied: files named Sensing.swift, Eyes.swift, photon-grain.lua, PhotonGrain*.swift, anything under Tests/GrainReliability, and font files were never read, hashed or diffed.

## Result by category (counts of files, outside snapshots/)
| Category | Files | Notes |
| --- | --- | --- |
| credential-shaped strings | 4 | all 4 are copies of one file name, SubtitleView.swift, under artifacts/HDR-P-GOR-114-115-source-review/. Pattern-level hit only (a key=value style assignment with a long quoted value). NOT verified whether it is a real secret; not opened beyond the pattern test. Needs a human or desk look. |
| absolute home paths | 918 | pattern /Users/<name>/ or /home/<name>/ with common placeholder names excluded. Mostly build output under native/build* (see below) and receipts/198j-L2-H0609-review (12). NOT verified whether the user name is a real person. |
| email addresses | 25 | docs, run-proven receipts, a few scripts and tests. Pattern-level; some may be example or noreply addresses. NOT verified. |
| phone numbers | 4 | pattern-level, all in inputs/198k/reporter-*/files/archive/gor/architecture/manifest.tsv (4 reporters). Likely digit sequences in a manifest, not phones. NOT verified. |
| licensed font names | 52 files mention a font name | generic list of commercial family names in the pattern, name-only mentions. Font FILES (with bytes) outside snapshots/: 0. |
| font files with bytes | 0 outside snapshots/ | 30 font files are tracked, all inside snapshots/ (5 per snapshot: 2ddfc14e, 4f8ae6aa, LATEST, a8153e1a, c050ad2e, e789bae7; file types woff2 x2, ttf x2, otf x1 per snapshot, under archive/gor/Resources/...fonts). Listed here only as a count by path family; excluded from the scan. If snapshots/ is public, these are the licensed-font risk. |
| binaries (file not text, NUL byte in first 8 KB) | 6500 | see breakdown |
| held files (listed, not opened) | 9 | see table |

Empty categories: font files with bytes outside snapshots/ (0). Symlinks, unreadable files: none found (categories absent). No category among the above is certainly clean of false positives or negatives; the regexes are heuristics.

## Binary breakdown
By extension: .o 3018, .png 92, .swiftdoc 54, .swiftmodule 54, .swiftsourceinfo 54, .a 28, .ts 24 (likely MPEG-TS media, not TypeScript), .gz 21, .db 10, .tar 6, .tgz 5, no extension 4, other 3134 remainder under various extensions (see PATHS.tsv).
By directory: native/build33 2407, native/build32 2298, native/build31 803, native/build30 799, native/build29 35, native/build14 28, native/build27 25, returns/RET-W0284-avformat-einval 24, native/build15 15, packets/w-0249-settings-execution 8, fixtures/R6 6, evidence/G0826-c-pgs-bbf8d99 5, native/build28 5, packets/w-0218-photon-source-noise 5, native/build17 4, native/build13 3, kits/n03-negstart-mismatch 2, packets/199bm 2, receipts/199r-cache-r4-ingested 2, receipts/199r-second-returns 2

## Home-path hits by directory
native/build33 199, native/build32 198, native/build31 191, native/build30 103, native/build14 40, native/build29 40, native/build28 17, native/build21 15, native/build15 12, receipts/198j-L2-H0609-review 12, native/build27 10, native/build34 9, native/build35 9, native/build20 8, native/build22 8, native/build23 8, native/build26 8, receipts/197f 5, native/build25 4, native/build18 3, packets/W-gdb-ops-photon-v4-inputs 3, receipts/H0614-Ops-review 3, native/build13 2, native/build17 2, packets/198y 2

## Small categories, path and category (whole list)

| Path | Category |
| --- | --- |
| artifacts/HDR-P-GOR-114-115-source-review/computed-state-fix/SubtitleView.swift | credential-shaped |
| artifacts/HDR-P-GOR-114-115-source-review/gor-candidate/SubtitleView.swift | credential-shaped |
| artifacts/HDR-P-GOR-114-115-source-review/shell-handoff/SubtitleView.swift | credential-shaped |
| artifacts/HDR-P-GOR-114-115-source-review/subtitle-availability-guard/SubtitleView.swift | credential-shaped |
| inputs/198k/reporter-353e61d8/files/archive/gor/architecture/manifest.tsv | phone |
| inputs/198k/reporter-868b164b/files/archive/gor/architecture/manifest.tsv | phone |
| inputs/198k/reporter-8cabab72/files/archive/gor/architecture/manifest.tsv | phone |
| inputs/198k/reporter-d5c6a9e7/files/archive/gor/architecture/manifest.tsv | phone |
| GROUP-INBOX.md | email |
| packets/198w-in2tinct/629d4fb-grain.diff | email |
| packets/199c/10-launch-rebase/archive/gor/tools/gor-periodic-capture.py | email |
| packets/M2-ARCHIVE-PCM-01.run-proven.md | email |
| packets/M2-ARCHIVE-PCM-02.md | email |
| packets/M2-REDIRECT-PCM-01.run-proven.md | email |
| packets/M2-TLS-VERIFIED-PCM-01.run-proven.md | email |
| packets/M2-YTDLP-BASELINE-01.run-proven.md | email |
| packets/W-gdb-007.run-proven.md | email |
| packets/W-gdb-021.md | email |
| packets/W-gdb-021.run-proven.md | email |
| packets/W-gdb-037.md | email |
| packets/W-gdb-037.run-proven.md | email |
| packets/W-gdb-057.run-proven.md | email |
| packets/W-gdb-ops-198h-smoke-example/photon-v4/tests/mpv041-shipping-smoke.py | email |
| packets/W-gdb-ops-photon-v4-inputs/real-content-v1/real-corpus.py | email |
| packets/history/W-gdb-007.prior.fc5229ec.md | email |
| packets/history/W-gdb-037.pre196y.9a3a51d0.md | email |
| packets/history/W-gdb-037.prior.89a97a77.md | email |
| packets/history/W-gdb-037.prior.9af1ff82.md | email |
| packets/history/W-gdb-037.prior.cfedcacd.md | email |
| receipts/197f/tls-completed-replays/candidate-original.md | email |
| receipts/197g/candidates/open-url/open-url-tests-main.swift | email |
| scripts/test-check-packet.py | email |
| tools/check-identity.sh | email |

## Licensed font name mentions, by directory
native/build26 4, native/build27 4, native/build29 4, native/build31 4, native/build32 4, native/build33 4, fixtures/R6 2, native/build25 2, packets/198y 2, packets/199j 2, GROUP-INBOX.md 1, fixtures/R6-CONTRACT-MAP.md 1, inputs/198k 1, native/build19 1, native/build24 1, native/build28 1, native/build30 1, native/build34 1, native/build35 1, packets/198w-1nstinct 1, packets/198w-in2tinct 1, packets/199f 1, packets/199h 1, packets/dia-20261206-1910 1, packets/w-0212-sharpening-temporal-pumping 1, packets/w-0262-subtitle-encoding-detection 1, returns/entries-H0758-H0765.txt 1, returns/in2-1-r2 1, src/gor@5b41d868 1, src/gorav@4dbed5f4 1

## Held files, listed by path and category only (NOT opened, NOT hashed, NOT diffed)

| Path | Category |
| --- | --- |
| inputs/198k/mpv/scripts/photon-grain.lua | held: photon-grain.lua copy |
| packets/W-gdb-ops-p23-001-inputs/lua/photon-grain.lua | held: photon-grain.lua copy |
| packets/dia-20261206-1910/in2-4/Sensing.swift | held: Sensing.swift |
| packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/Sources/GorAVPlaybackCore/PhotonGrainClock.swift | held: PhotonGrain*.swift |
| packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/Sources/GorAVPlaybackCore/PhotonGrainRuntime.swift | held: PhotonGrain*.swift |
| packets/dia-20261206-1910/in2-6/Eyes.swift | held: Eyes.swift |
| packets/w-0218-photon-source-noise/product-root-2044/matching-runtime/source/photon-grain.lua | held: photon-grain.lua copy |
| packets/w-0218-photon-source-noise/source/photon-grain.lua | held: photon-grain.lua copy |
| src/gor@5b41d868/Resources/vendor/mpv/scripts/photon-grain.lua | held: photon-grain.lua copy |

## Not done / not measured
- Contents of snapshots/ (14792 files) not scanned.
- Held files not scanned at all, so the public-safety state of those 9 paths is unknown.
- Hits are pattern-level; no hit was classified as a real secret, real person or real phone number.
- Binaries were not inspected beyond the NUL-byte check; build objects (.o, .a, .swiftmodule, .db) may embed paths or strings, not searched.
- Binary files were not searched for credential strings or paths.
- Git history was not scanned, only the tree at the pinned HEAD.
- Not run: file(1) itself; the NUL-byte test stands in for it.
