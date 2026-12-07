# returns/1ns-18 CARDS-STATUS: one status table for the 40 open 199eb cards (lab 1ns)

Base: bridge HEAD 6ecd8344c66c2a72173c763c6afc61f53d799a8b. Sources merged: returns/1ns-3/RECITE.md (cards 07..20, base f2bf138e), returns/1ns-7/RETARGET.md (retarget text, snapshot HEAD 2006f7c1), returns/1ns-11/RECHECK.md (65 of 68 cites confirmed; corrections applied below), returns/1ns-14/RECITE-21-40.md (cards 21..40, HEAD 7702976e). Read-only merge: no code compiled or run (NOT_COMPILED / NOT_RUN; Swift, node and macOS needed for any behaviour claim). No source file was re-opened for this row, so every cell is the cited return's claim, not a new check. No hold file was opened.

States: open = change not in the file, card still stands; applied = change already in the file (reconcile, then close or narrow); wrong target = the card's file does not carry the subject; stale = file moved since the card (snapshot differs) or card cannot be acted on as written; unknown = no covering return.
When 1ns-3 and 1ns-7 disagree, 1ns-7 wins (it read the snapshot and says it corrects 1ns-3 on card 13); 1ns-11 corrections are applied. Line numbers are snapshot lines (cards 07..20) or attached-file lines (cards 21..40); recheck on the gor delivery tip ffb1ee73, which is not on the bridge.

| Card | State | Retarget text (from the return) | Owner must supply |
| --- | --- | --- | --- |
| 01 | UNKNOWN | none: not covered by 1ns-3, 1ns-7, 1ns-11 or 1ns-14 | see list item 11 |
| 02 | UNKNOWN | none: not covered | see list item 11 |
| 03 | UNKNOWN | none here. 1ns-3 says it was already retargeted to 1a2ed9a3 and it is outside 07..20 | see list item 11 |
| 04 | UNKNOWN | none: not covered | see list item 11 |
| 05 | UNKNOWN | none: not covered | see list item 11 |
| 06 | UNKNOWN | none: not covered | see list item 11 |
| 07 overlay-instance-binding | stale | Base is the snapshot App/AppDelegate.swift. Change lands in attachOverlay(axWindow:) (:1991) where controller = ctrl (:2025-2026) replaces the single AppDelegate.controller (:86). Bind overlayWin (:85, not :84) and controller as one pair and make releaseOldController (:2106, print only) release the previous pair. | Premise answer (item 1) |
| 08 crop-fit-source-first | applied | Final window fit is PPController.refitWindowForCrop (:3893). Source crop first already coded: applyOpeningFitIfArmed (:1120) holds while cropPacketAcceptance is "awaiting", 0.5 s bound (:1131-1136), layout-ready via noteCropPacketReceipt (:1396, call :1422). Review those call sites, close if they match. 1ns-11: Change line MATCHES. | none |
| 09 overlay-close-cleanup | stale | No function closes one overlay; only exit path is the mpv terminationHandler (:1535), ending in NSApp.terminate (:1544). Add one private method (suggested closeOverlay(), name needs card approval) that calls stopOverlaySync() (:2179), removes appActivationObservers (:2050-2053), orders out and nils overlayWin, removes tiling observers (:3946-3951). Card must name the caller. | Premise answer (item 1); approval of the method name |
| 10 tiling-hotpath | wrong target | Viewport.swift is the wrong file. Window enumeration is PlayerPeerObservation.observe called from retilePlayerWindow (AppDelegate.swift:4424, also :4517, :4556), debounced by scheduleRetile (:4406). Cache site is inside observe. "Checked twice" comment is at :4417-4418. Retarget to the file declaring PlayerPeerObservation. | Whole file declaring PlayerPeerObservation and PlayerPeerMarkerMap (item 4) |
| 11 wt-waiter-precedence | applied | _refreshWaiterPriority (wt_server.mjs:2673) already picks one analysis waiter piece at priority 1 only when _playbackWaiterPiece (:2669) finds no live playback waiter. Review against "bounded, without stealing a waiting playback cursor" and close if it holds. NOT_RUN (needs node and a torrent fixture). | none |
| 12 wt-stale-analysis | open | No retarget in 1ns-7. 1ns-3: file identity TRUE; analysisEpoch (:839) and token fencing exist for playback; no equal fence on analysis waiters found. | none |
| 13 popular-knaben | applied | Already present: MagnetBrowser.popular() (:1410) fetches api.knaben.org/v2/browse (:1438), parse at :1950-1962. Close unless a live v2 reply breaks the "total" check. Corrects 1ns-3 (which said UNKNOWN). Envelope not verified live (NOT_RUN). | A live Knaben v2 browse reply, only if the envelope must be proven (item 9) |
| 14 popular-bt4g | open | No retarget in 1ns-7. 1ns-3: file identity TRUE, file already carries a 199eb-14 follow-up (:1104) so it may be partly applied; not narrowed further. | none |
| 15 popular-nyaa | open | No retarget in 1ns-7. 1ns-3: nyaa is a search feed only (:1371, :1408), no popular ordering; defect still open. | none |
| 16 lane-e-binding | applied | Already bound to one lease: exportStartFromPanel builds ExportControllerLegs(box: exportLease) (PPController.swift:116); production passes legs.box to bindRun (ExportRunComposition.swift:303-304); same box to ExportLeasePixelSource (:68). Reconcile and close. bind is :303-309, scopeBusy :310. | none |
| 17 lane-e-lifecycle | open | Edit points: ExportRunLeaseBox.abandon(epoch:) (ExportRunLease.swift:333), ExportStartOperation.cancel (:194), finish (:218), work (:228), b.source.cancel() (:245). "Exactly once" rests on ExportLeasePixelSource.cancel(), whose declaration is not on the bridge. Check the earlier race-test claim in GROUP-INBOX.md first (1ns-3). Retarget text to 1a2ed9a3 not found in INBOX. | Whole file declaring ExportLeasePixelSource (item 2) |
| 18 lane-e-construction | stale | Base is the snapshot ExportEncoder.swift, which already has the reason field (:488) used in framesBakedLeg (:531). Cannot say what to apply: contracts 68db5274 and 3c8a65bc are not in bridge git (git cat-file fails) and appear only in card 18 and returns. | Contracts 68db5274 and 3c8a65bc as whole files or text (item 3) |
| 19 encode-menu-location | applied | Already top-level: AppDelegate.swift:3432 adds an "encode" item separate from "photon" (:3416-3417), :3434 installs rows. Legacy tags in UI/ExportMenu.swift:263-270 mention a nested item. Reconcile and close. 1ns-11: Change line MATCHES. Duplicate-row check NOT_RUN. | One menu run on a Mac to confirm no duplicate "encode" row (item 10) |
| 20 encode-output-start | applied | Start already runs the real operation (AppDelegate.swift:1388, PPController.swift:109-125, ExportAsSeenAction.swift:67-75). .noProvider only when no provider is installed (:142). Keep only the output-name part; stem-gor.ext naming has no string in the Export files. 1ns-11: PARTLY MATCHES. | Whole file declaring ExportStartAssembly (item 5) |
| 21 transfer-tag-authority | applied | Reconcile, then close. transferVerdict (ExportColour.swift:273-279) already accepts only bt709 and carries the tag in the refusal. Narrow to: show the verdict text where it is dropped (see 23). | none |
| 22 transfer-mpv-mapping | applied | Reconcile, then close; or retarget to ExportColour.swift:268 for a numbered citation. Transfer gate at ExportEncoder.swift:1295, flag parse :276-277. | none |
| 23 transfer-preflight-ui | open | Add ExportEncoder.swift:1295 (where the tag text is dropped) as a second file. ExportAsSeenAction.swift:191 prints a generic refusal; preflight reads the tag (:97-99) but never calls transferVerdict. | none |
| 24 transfer-frame-source | wrong target | Retarget to Player/ExportRunComposition.swift (frame identity :410-411, identityUnavailable :401) and App/ExportAsSeenAction.swift (playingSourceIdentity :241-256). | none |
| 25 transfer-source-switch | applied | Applied elsewhere: ExportEncoder.swift:1294 (epoch must equal current load epoch) and ExportAsSeenAction.swift:19, :105-108, :238-244. Reconcile; narrow to any gap between preflight and Start. Whether a gap remains is unknown. | none |
| 26 arch-instance-transport | applied | Reconcile, then close. ExportCommandTag with connection, session, opening checked in admitExportLine (MPVCommand.swift:1052-1054). | Which "proven unsafe reroutes" the card means (item 6) |
| 27 arch-outbox-admission | applied | True leg done (MPVCommand.swift:1038-1056). False-means-immediate-fallback leg has no caller in this file; retarget it to the ExportLeasePixelSource caller. | Whole file declaring ExportLeasePixelSource (item 2) |
| 28 arch-outbox-partial | applied | Reconcile, then close. One write cursor, partial line finished or killed first (MPVCommand.swift:979-982, :1134); drops counted (:984-985, :1150-1152). | none |
| 29 arch-source-cancel | wrong target | CropProbeTransport.swift is a 58-line pass-through with no cancellation. Retarget to Picture/CropDetector.swift (goreda's 03 retarget file). Whether the change is applied there is unknown (not opened by 1ns-14). | Whole Picture/CropDetector.swift (item 7) |
| 30 arch-export-stop | applied | Reconcile, then close or narrow to the playback-blocking question. .tearingDown (ExportRunComposition.swift:115-116), terminal rules :122-127. "Without blocking playback" unknown from this file. | none |
| 31 pip-action-target | open | Add UI/MenuActions.swift:1760-1779 (menuPictureInPicture) as the action site. AppDelegate toggleEmbeddedPiP (:1161-1162) silently does nothing when goravHost is nil. Card blob mismatch is the pre-projection blob (sha256 matches). | Whole UI/MenuActions.swift (item 8) |
| 32 pip-menu-state | wrong target | ExportMenu.swift has no PiP code. Retarget to UI/MenuActions.swift (:1700, :1760, :1777). Availability-versus-capability audit not done. | Whole UI/MenuActions.swift (item 8) |
| 33 pip-owner-lifetime | open | PiP state is read from the app-wide delegate, not the controller (PPController.swift:3462, :3503, :3905). Also AppDelegate.swift:1161-1162 (one goravHost) and controller :86 (card 07). | none |
| 34 pip-fullscreen-fit | wrong target | Viewport.swift has no PiP exit path. Retarget to AppDelegate.swift:3149-3159 (restorePictureInPictureAfterFullscreen); probably applied there. | none |
| 35 pip-source-reopen | open | attachOverlay (AppDelegate.swift:1991) creates a new overlay window per call (:1995); no detach or replace-in-place function. Second-process part unknown. Blob mismatch as 31. | Premise answer (item 1) |
| 36 popular-status-coverage | applied | Reconcile, then close or narrow to "also list the answering providers". MagnetBrowser.swift:1421-1423, :762-783. | none |
| 37 popular-cancel-race | applied | Reconcile, then close. generation guards at :1352, :1413, :1397, :1459, :1479, :1534, :1661-1681. Tracker callbacks beyond these unknown. | none |
| 38 magnet-row-stability | open | sortRows (MagnetBrowser.swift:1807-1830) tie breaker ends at title only; row ids positional (:583-585) while signature uses infoHash or title (:516-517). | none |
| 39 crop-size-evidence | open | Narrow: add source width and height keys to allowedNumbers (Session/CropFitEvidenceEncoder.swift:26-31); only source_aspect (:28) exists. | none |
| 40 export-terminal-visibility | open | presentTerminal (ExportAsSeenAction.swift:188-211): terminal text goes to a transient HUD (:204) and a modal alert (:205-209); sticky line is used for start refusals only (:178). No persistent panel state after the alert closes. | none |

## Counts
Cards 40: UNKNOWN 6 (01..06), open 11 (12, 14, 15, 17, 23, 31, 33, 35, 38, 39, 40), applied 15 (08, 11, 13, 16, 19, 20, 21, 22, 25, 26, 27, 28, 30, 36, 37), wrong target 5 (10, 24, 29, 32, 34), stale 3 (07, 09, 18). 6 + 11 + 15 + 5 + 3 = 40.
By source: 07..20 (1ns-3, 1ns-7, 1ns-11) = 4 open, 6 applied, 1 wrong target, 3 stale. 21..40 (1ns-14) = 7 open, 9 applied, 4 wrong target, 0 unknown whole cards. 1ns-14 itself reports 7 TRUE, 13 STALE (9 applied, 4 wrong target); same numbers, different labels.
Integrity (as reported): sha256 matches 14 of 14 (07..20) and 20 of 20 (21..40). Blob matches 12 of 14 and 18 of 20: cards 07, 09, 31, 35 carry the pre-projection blob id.

## Owner must supply (de-duplicated)
1. Cards 07, 09, 35: is the defect replace-on-attach inside one player process, or two player processes? (AppDelegate.swift:4277 says each player is its own process.) Also approve the closeOverlay() name for 09.
2. Whole file declaring ExportLeasePixelSource (cards 17, 27).
3. Contracts 68db5274 and 3c8a65bc as whole files or text (card 18).
4. Whole file declaring PlayerPeerObservation and PlayerPeerMarkerMap (card 10).
5. Whole file declaring ExportStartAssembly, where the stem-gor.ext output name may live (card 20).
6. Which "proven unsafe reroutes" card 26 means.
7. Whole Picture/CropDetector.swift (card 29).
8. Whole UI/MenuActions.swift (cards 31, 32; only grepped so far).
9. A live Knaben v2 browse reply, only if the card 13 envelope must be proven.
10. One menu run on a Mac to confirm no duplicate "encode" row (card 19).
11. Cards 01..06: the return or card text that covers them, or confirmation that they are out of this table. Card 03's retarget text to 1a2ed9a3 was not found by 1ns-3.
12. Git object 1a2ed9a3 and the gor delivery tip ffb1ee73 (neither is on the bridge): the pin cannot be checked, and every line number here should be rechecked there.

## Notes for goreda (not owner input)
- Card links for 21..40 point at packets/199ef/ but the files are at repo root 199ef/ (1ns-14).
- 1ns-3 said no retarget text for cards 10 and 17 was in INBOX-1NSTINCT.md; 1ns-14 found 1a2ed9a3 mentions only for 03, 10, 17 retargets, so the 03/10/17 retargets exist somewhere but 1ns-3's grep missed or differs. Not resolved here.

Secret scan: clean. Only line numbers, symbol names, short object ids and commit shas appear. No budget numbers, no credentials.
