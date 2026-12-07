# 1ns-24 VENDOR-RECHECK (second reading of returns/1ns-22/VENDOR-REVIEW.md)

Lab: 1ns. Bridge repo https://github.com/goreda/bridge.git, HEAD e689bb05ecab9f6d01ef2eb5b151118d1ef34b2c (the 1ns-22 review cites HEAD 9d88051a; same snapshots/LATEST content assumed, not diffed).
Base: snapshots/LATEST/archive/gor (G) and snapshots/LATEST/gorav (V), both read from a fresh Linux checkout. Camera/ excluded (no Camera directory exists under G/Packages/gorav or V, so the exclusion removes 0 files).
Labels: every row below is EXECUTED on Linux (shell commands: find, comm, stat, sha256sum, file). Nothing compiled, nothing mocked. Read-only on bridge text.
Not opened: font bytes (stat only), photon-grain.lua (stat size only, no hash, no read), Sensing/Eyes/PhotonGrain files, Tests/GrainReliability. The mus2 binary was only type-checked with `file` (header).
Notation: P = Packages/gorav under G, i.e. `cd snapshots/LATEST/archive/gor/Packages/gorav`. L(x) = `find x -type f -not -path '*/Camera/*' | sort`.

## A. Counts (section 3)

| Claim | Command | Result | Match |
| --- | --- | --- | --- |
| gor side has 433 files | `cd P; find . -type f -not -path '*/Camera/*' \| wc -l` | 433 | yes |
| gorav side has 878 files | `cd V; find . -type f -not -path '*/Camera/*' \| wc -l` | 878 | yes (regular files only, see caveat 1) |
| 412 paths on both | `comm -12 g.txt v.txt \| wc -l` | 412 | yes |
| 21 only in gor | `comm -23 g.txt v.txt \| wc -l` | 21 | yes |
| 466 only in gorav | `comm -13 g.txt v.txt \| wc -l` | 466 | yes |
| Identity: 412+21=433, 412+466=878 | arithmetic | 433, 878 | yes |
| The 21 gor-only paths are the listed ones | `comm -23 ... \| diff - <21 paths copied from review section 3>` | no diff, 21 of 21 identical | yes |
| gorav-only top groups (Tests/labs 388 in total across p-* dirs) | `comm -13 ... \| awk -F/ ... \| uniq -c` | Tests/labs 388, Sources/GorAVPlaybackCore 14, Tests/facade 9, Tests/CaptureStats 7, Sources/live-control-tests 5 ... | consistent with review (labs 88+52+48+39+28+25+24+17+16+14+11+9+9+8 = 388; spot-checked only, per-directory counts not each re-run, see not done) |

## B. The 34 size-difference paths (section 4)

| Claim | Command | Result | Match |
| --- | --- | --- | --- |
| 34 same-path files differ in size | `comm -12 g.txt v.txt \| while read p; do [ $(stat -c%s G/$p) != $(stat -c%s V/$p) ] && echo $p; done \| wc -l` | 34 | yes |
| Path list and both byte values as in review | same loop printing `path: a vs b`, `diff` against the 34 review lines (sorted) | no diff, 34 of 34 identical (paths and both sizes) | yes |
| 378 paths equal size | 412 - 34 | 378 | yes (not byte-compared, as the review says) |
| Examples: MetalPresenter 82912 vs 34252, MetalRenderer 134163 vs 99470, EmbeddedSession 112352 vs 90918, AudioUnitSink 93618 vs 74671 | stat | same | yes |

## C. Sizes in section 5 and section 2 (bytes, `stat -c%s`, in G)

| Claim (path, review bytes) | Result | Match |
| --- | --- | --- |
| Packages/gorav-provider/ffmpeg-7.1.tar.xz 11011364 | 11011364 | yes |
| Packages/gorav-provider/ffmpeg-894da5ca-refetch.tar.xz 10842412 | 10842412 | yes |
| Resources/vendor/mus2/mus2 9156304 (Mach-O) | 9156304; `file`: Mach-O 64-bit arm64 executable | yes |
| Resources/icon/_icon.psd 3335952 | 3335952 | yes |
| tools/depth_analysis/kit/x2_tos_reference/tos_depth_minmax_320x180_fp16.npz 3258814 | 3258814 | yes |
| tools/depth_analysis/golden/entry_cg_vr180/depth_shot_00000.mp4 657391 | 657391 | yes |
| ...depth_shot_00000.dzc 1572219 | 1572219 | yes |
| tools/__pycache__/structure-freeze.cpython-310.pyc 3724 | 3724 | yes |
| tools/__pycache__/vr180_render_ref.cpython-310.pyc 11633 | 11633 | yes |
| tools/depth_analysis/__pycache__/align.cpython-310.pyc 5348 | 5348 | yes |
| tools/depth_analysis/__pycache__/cache.cpython-310.pyc 6262 | 6262 | yes |
| Tests/ThreeDAutoRoute/pipeline192d_measurement.log 164963 | 164963 | yes |
| Tests/ThreeDAutoRoute/held_pose_measurement.log 135974 | 135974 | yes |
| Tests/ThreeDAutoRoute/surface_anchor_measurement.log 39904 | 39904 | yes |
| Tests/Structure/overlay-old-sources.json 3878514 | 3878514 | yes |
| architecture/manifest.tsv 1551311 | 1551311 at G/architecture/manifest.tsv (not under Tests/Structure) | yes (path is G/architecture/, review wrote it without a root) |
| architecture/policy.tsv 645398 | 645398 at G/architecture/policy.tsv | yes (same note) |
| LICENSED FONT Resources/vendor/fonts/DMTLLVIPWeb-Regular-6a47c86c.woff2 24794 | 24794 (stat only) | yes |
| LICENSED FONT Resources/fonts/DMTLLVIPWeb-Regular-6a47c86c.woff2 24794 (duplicate) | 24794 (stat only) | yes |
| LICENSED FONT Resources/vendor/mpv/fonts/Ackerhof.otf 100652 | 100652 (stat only) | yes |
| Resources/fonts/sixa/Exposure-VAR.ttf 1284444 | 1284444 (stat only) | yes |
| Resources/fonts/sixa/Milling-TriplexVAR.ttf 254100 | 254100 (stat only) | yes |
| Resources/vendor/mpv/scripts/photon-grain.lua 104954 | 104954 (stat only, not opened, not hashed) | yes |
| mus2.py 42290, mus2.spec 659 | 42290, 659 | yes |
| megajs main.browser-es.mjs 535980, main.browser-umd.js 237538, main.node-cjs.js 74070, main.node-es.mjs 72440 | 535980, 237538, 74070, 72440 | yes |
| readable-stream/lib/_stream_readable.js 36023 | 36023 | yes |
| webtorrent/lib/torrent.js 73967 | 73967 | yes |
| wt_server.mjs 263818 | 263818 | yes |
| VENDOR.md 1736 | 1736 (at G/VENDOR.md) | yes |
| tools/sync-gorav-vendor.py 3859; Tests/VendorSync/run.py 3050; update-chromium.py 8889 | 3859; 3050; 8889 | yes |
| photon.lua 426135, vr180-look.lua 135806, clip.lua 68797 | 426135, 135806, 68797 | yes |
| P-A3-SubtitleLayout (gorav side): EXPECTED.md 3024, MANIFEST.sha256 1826, README.md 1271, SPEC.md 4543, TEST-LOG.txt 3991 | 3024, 1826, 1271, 4543, 3991 | yes |
| Fixtures: 6 files, 38 to 661 | 88, 372, 661, 77, 38, 117 (6 files, min 38, max 661) | yes |
| photon-live-control.lua gorav copy 5014 | 5014 | yes |

## D. Other counts in the review

| Claim | Command | Result | Match |
| --- | --- | --- | --- |
| archive/gor vendor-named files 166 | `find G -type f -not -path '*/Camera/*' \( -iname '*vendor*' -o -ipath '*vendor*' \) \| wc -l` | 166 | yes |
| gorav snapshot vendor-named files 20 | `find V -type f -ipath '*vendor*' \| wc -l` | 20 | yes |
| Inside gor, the gorav copy has 9 vendor-path files (8 swift + 1 lua) | `find G/Packages/gorav -ipath '*vendor*' -type f \| wc -l` | 9 | consistent (review: 8 both-side files + the lua) |
| mega_relay node_modules "about 100 files" | `find ... -type f \| wc -l` | 101 | yes (about) |
| webtorrent lib 12 files | same | 12 | yes |
| photon-live-control.lua sha equal in both places (4b8ec6a5...6da6b76) | `sha256sum` of V/.../vendor/photon-live-control.lua, G/Resources/vendor/mpv/scripts/photon-live-control.lua, G/Packages/gorav/.../vendor/photon-live-control.lua | all three 4b8ec6a5b8e2f23be36900fc95e9c34a87705673bf2bef4fec69789401da6b76 | yes |
| 15 .pyc, 14 *_measurement.log in ThreeDAutoRoute | find counts | 15 .pyc under G (review names 4); 14 measurement logs (review: 3 named + about 12 smaller, i.e. about 15) | roughly; review wording "~12 smaller" vs 11 found, see caveat 3 |

## Count line
Checked 51 table rows: 50 match (yes), 1 loose (caveat 3), 0 wrong. Counts 21 / 466 / 412 and the 34 size pairs: all exact. All binary, archive and licensed-font sizes: exact.

## Caveats (numbers or wording to know, none changes a count above)
1. gorav side contains 11 symlinks (e.g. Tests/CaptureStats/*.swift 8, Sources/cache-parity-tests/Sources/cache-parity-tests/*.swift 3). The 878 and 466 count regular files only (`find -type f`). With symlinks counted, V would be 889 and gorav-only 477 (gor side has 0 symlinks). The review does not say this. Whether the symlinks survive in the bridge/clone matters for the refresh file list.
2. architecture/manifest.tsv and policy.tsv are at the gor root (G/architecture/), not under Tests/Structure. Review wording is ambiguous, sizes are right. VENDOR.md is at the gor root, not under Resources/vendor/.
3. Review says "~12 smaller *_measurement.log" in Tests/ThreeDAutoRoute. Executed count: 14 files total, so 11 besides the 3 named. Minor wording.
4. The review cites bridge HEAD 9d88051a; this recheck ran on e689bb05. snapshots/LATEST was not diffed between the two.

## Not done / not measured
- Per-directory counts of the 466 gorav-only list (only top group totals and Tests/labs total checked).
- Byte comparison of the 378 equal-size paths (not asked).
- Which file is newer for the 34 differing paths; size does not say.
- No hash of any font, photon-grain.lua or binary. No compile.
- FILELIST.txt: not on the bridge; nothing checked against it.
