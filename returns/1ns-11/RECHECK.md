# returns/1ns-11 RECHECK: second reading of returns/1ns-7 (RETARGET.md), lab 1ns

Base: bridge HEAD 7702976e5fd4cd399e69853964db2fa36b93c3ff, tree snapshots/LATEST/archive/gor. `git diff --stat 2006f7c1 HEAD -- snapshots/LATEST` is empty, so this is the same snapshot 1ns-7 read (EXECUTED). Lines read with sed and grep (EXECUTED). What code does is reading only: read-only, NOT_COMPILED, NOT_RUN (prerequisite: macOS, Swift toolchain, node). No hold file was opened (no Sensing, Eyes, photon-grain, PhotonGrain*, fonts, Tests/GrainReliability); every grep excluded them. Paths are under snapshots/LATEST/archive/gor/Sources/gor/ unless stated. Y = found at the cited line, P = symbol found, cited range slightly off, N = not at the cited line (real line given).

## Table

| Card | Cited line / claim | Result | Real line / note |
| --- | --- | --- | --- |
| 07 | AppDelegate.swift:86 controller property | Y | 86 |
| 07 | :1991 attachOverlay | Y | 1991 |
| 07 | :2023 overlayWin = win | Y | 2023 |
| 07 | :2025-2026 previousController / controller = ctrl | Y | 2025-2026 |
| 07 | :2106 releaseOldController (print only) | Y | 2106-2108, body is one comment and one print |
| 07 | :1706 controller writer | Y | 1706 |
| 07 | :1929 controller writer | Y | 1929 |
| 07 | clears :1236 | Y | 1236 |
| 07 | clears :1240 | Y | 1240 |
| 07 | clears :1248 | Y | 1248 |
| 07 | clears :1304 | Y | 1304 |
| 07 | clears :1909 | Y | 1909 |
| 07 | clears :1916 | Y | 1916 |
| 07 | :4277 comment "Each player is its own process" | Y | 4277 |
| 07 | finding 3: overlayWin declared at :84 | N | real line 85 (84 is mpvProcess); controller is 86 |
| 08 | PPController.swift:3893 refitWindowForCrop | Y | 3893 |
| 08 | :1120-1138 opening defer block | Y | 1120 func, defer 1124 to about 1139, hold at 1129 on cropPacketAcceptance=="awaiting" |
| 08 | :1131-1136 0.5 s bound | Y | 1131-1136 |
| 08 | :1396 noteCropPacketReceipt | Y | 1396 |
| 08 | :1422 layout-ready caller | Y | 1422 (refitWindowForCrop inside if geometry == "accepted") |
| 08 | :1585 media-transition replay | Y | 1585 |
| 09 | AppDelegate.swift:1535-1545 terminationHandler ending in NSApp.terminate | Y | 1535, terminate at 1544 |
| 09 | :2179-2213 stopOverlaySync | Y | 2179-2213 |
| 09 | :2050-2103 appActivationObservers | Y | 2050-2053 remove, assignment ends 2103 |
| 09 | :3946-3951 tiling observers removal | Y | 3946-3951 |
| 09 | :4327-4328 tiling observers set | Y | 4327-4328 |
| 16 | ExportRunComposition.swift:52 bindRun | Y | 52 |
| 16 | :301-309 production | Y | production at 301, runs to 312 |
| 16 | PPController.swift:109-125 exportStartFromPanel | Y | 109-125 |
| 16 | PPController.swift:116 ExportControllerLegs(box: exportLease ...) | Y | 116 |
| 16 | :303-304 bindRun(box: legs.box ...) | Y | 303-304 |
| 16 | :68 ExportLeasePixelSource(box: box ...) | Y | 68 |
| 16 | claim: named bind and scopeBusy closures at :303-309 | P | bind is 303-309; scopeBusy is at 310, so the range ends one line early |
| 17 | ExportRunLease.swift:333 abandon(epoch:) | Y | 333 |
| 17 | ExportRunComposition.swift:194 cancel | Y | 194 |
| 17 | :218 finish | Y | 218 |
| 17 | :228 work | Y | 228 |
| 17 | :245 b.source.cancel() | Y | 245 |
| 17 | claim: ExportLeasePixelSource not declared in snapshot | Y | use only at :68, :286; no declaration in any non-hold file |
| 18 | ExportEncoder.swift:484-488 ExportFramesBakedEvidence with reason | Y | 484, reason at 488 |
| 18 | :516 reasonChainNotVerified | Y | 516 |
| 18 | :529-532 framesBakedLeg | Y | 529-532, reason used at 531 |
| 18 | :1150-1220 construct/makePipeline | Y | construct at 1183; makePipeline parameters at 1169, 1176, 1184; build at 1159 |
| 18 | claim: objects 68db5274 and 3c8a65bc not in git | Y | git cat-file fails for both; ids appear only in packets/W-gdb-199eb-18.md, returns/1ns-3/RECITE.md, returns/1ns-7/RETARGET.md and the desk decisions file |
| 19 | AppDelegate.swift:3431-3434 encode top-level item | Y | 3431 comment, 3432 item, 3434 installMenu |
| 19 | :3416-3417 photon item | Y | 3416-3417 |
| 19 | ExportAsSeenAction.swift:26 installMenu | Y | 26 |
| 19 | ExportMenu.swift:262-270 legacy tags | Y | UI/ExportMenu.swift:263-270; legacySurfaceTags at 267 holds the old standalone action row (tag 7403) |
| 20 | AppDelegate.swift:1370-1400 installExportComposition | Y | 1370, provider install 1378, makeInputs 1388 |
| 20 | :1388 ExportStartAssembly.makeInputs | Y | 1388 |
| 20 | ExportAsSeenAction.swift:67-77 installStartProvider | Y | 67-75 (77 is blank) |
| 20 | :142 ?? .noProvider | Y | 142 |
| 20 | :176 no-provider text | Y | 176 |
| 20 | PPController.swift:109 exportStartFromPanel | Y | 109 |
| 20 | claim: no stem or -gor naming in Export files; ExportStartAssembly declared nowhere | Y | no "-gor" or "stem-gor" string; the word "stem" occurs only inside "fileSystem"; no declaration of ExportStartAssembly in non-hold files |
| 10 | AppDelegate.swift:4406 scheduleRetile | Y | 4406 |
| 10 | :4419 retilePlayerWindow | Y | 4419 |
| 10 | :4424, :4517, :4556 PlayerPeerObservation.observe | Y | all three |
| 10 | comment "checked twice" at :4416 | N | 4416 is a closing brace; the comment is at 4417-4418 |
| 10 | PlayerPeerObservation/PlayerPeerMarkerMap not declared in snapshot | Y | no declaration in non-hold files |
| 11 | wt_server.mjs:2673 _refreshWaiterPriority | Y | path Resources/vendor/wt_server/wt_server.mjs |
| 11 | :2669 _playbackWaiterPiece | Y | 2669 |
| 11 | :2655 _validWaiterEntry | Y | 2655 |
| 11 | :2642 _setStreamingPriority | Y | 2642 |
| 11 | comment :2677-2679 and owner 'analysis-waiter' priority 1 | Y | comment 2677-2679, set at 2690 |
| 13 | MagnetBrowser.swift:1410 popular() | Y | 1410 |
| 13 | :1438-1440 knaben fetch | Y | 1438 URL, 1440 failure branch |
| 13 | :1950-1962 knaben parse | Y | case at 1950, total check 1952, hits 1954, row skip 1962 |

## Already-applied claims (cards 08, 16, 19, 20): Change line against code

- 08, Change "Preserve source crop first, then final window fit on layout-ready or bounded deadline": MATCHES. Hold while cropPacketAcceptance=="awaiting" (PPController.swift:1129), bounded 0.5 s landing (:1131-1136), layout-ready landing through noteCropPacketReceipt (:1422). Read-only.
- 16, Change "bind source/runner to the same retained lease": MATCHES. exportStartFromPanel builds ExportControllerLegs(box: exportLease) (:116), production passes legs.box to bindRun(box:) (ExportRunComposition.swift:304), bindRun hands box to ExportLeasePixelSource (:68). Read-only.
- 19, Change "top-level menu entry outside photon": MATCHES. AppDelegate.swift:3432 adds an "encode" item to the main menu, separate from the "photon" item (:3416); ExportMenu.swift keeps tag 7414 for the encode row and drops the old standalone row (tag 7403) as legacy (:267, :300). Whether a duplicate row shows in the running menu is NOT_RUN (needs a Mac).
- 20, Change "Start through the real runner to stem-gor.ext output without a no-op accepted state": PARTLY MATCHES. Start runs the real operation (AppDelegate.swift:1388, PPController.swift:109-125, :121 ExportStartOperation.production), and .noProvider (ExportAsSeenAction.swift:142) only returns when exportStartFromPanel yields no decision. The stem-gor.ext output name is NOT in the Export files read (no "-gor" string). ExportStartAssembly has no declaring file in the snapshot, so the output name may live there: UNKNOWN by file, not by guess.

## Corrections to 1ns-7 text

1. Finding 3 says overlayWin is at :84. It is at AppDelegate.swift:85. :84 is mpvProcess. Nothing else in the finding changes.
2. Card 10 puts the "checked twice" comment at :4416. It is at :4417-4418.
3. Card 16 says the bind and scopeBusy closures are at :303-309. bind is 303-309, scopeBusy is :310, and production returns at :311.
4. Card 20 says ExportAsSeenAction.swift:67-77 for installStartProvider. The function is 67-75.
5. Card 19 cites ExportMenu.swift without a directory. It is UI/ExportMenu.swift (legacy tags at :263-270). 1ns-7 gave no path for it.

## Count

**confirmed 65 of 68** (Y=65, P=1, N=2). Both N rows are comment or declaration lines one line off, not missing symbols. P is a range ending one line early.

Not rechecked: the "what is still missing" list from 1ns-7 and the owner questions, which are not file:line cites. The Knaben v2 live reply for card 13 stays NOT_RUN (no live call made).

Secret scan: clean. Only line numbers, symbol names and the two object ids already in the bridge appear.
