# returns/1ns-21 STALE-BATCH
Lab 1ns. Row 1ns-21. Bridge 9d88051a. Label: NOT_COMPILED, read-only. No code run, nothing mocked, nothing executed on Linux. Evidence: the five packet files plus returns/1ns-2 (STALE.md), returns/1ns-9 (port), returns/1ns-15 (second reading). Tip-side lines are Wireframe.swift / PipLayer.swift of the packet (read-only).

count: portable 67, needs-file 6, darwin-only 2 of 75
(75 = 68 in CameraWireframeChecks.swift + 7 in CameraPipChecks.swift. Of the 75, 14 were stale per 1ns-2; 61 were not stale and stay portable as written.)

Caveat on "portable": Wireframe.swift and PipLayer.swift import AppKit, so the gor module only builds on a Mac. Portable here means the test text uses no Darwin API of its own and its replacement comes from the packet's tip files. It does not mean it runs on Linux Swift 6.0.3. Only goreda's Mac compile settles that.

## Stale checks (14) and where each lands
| # | Test file:line | Symbol | Tip-side file:line | Class | Replacement |
| --- | --- | --- | --- | --- | --- |
| 1 | CameraWireframeChecks 395-396 | WireSwitches.initial(stored:) | Wireframe.swift:535,540 (5 storeKeys) | portable | 5-element arrays: [nil x5] -> [true x5]; [false,nil,true,nil,nil] -> [false,true,true,true,true] |
| 2 | CameraWireframeChecks 401-402 | initial(stored:) short array | Wireframe.swift:540 | portable | expect [true x5] and [false,true,false,true,true] |
| 3 | CameraWireframeChecks 409,411,413 | WireSwitches.load / save(flags:) | Wireframe.swift:548,559-560 | portable | 5-element flags in save and in both expectations (a 4-element save traps) |
| 4 | CameraWireframeChecks 422-423 | save / load | Wireframe.swift:559-560 | portable | save(flags: [true,true,true,false,true], ...), expect the same 5 |
| 5 | CameraWireframeChecks 442 | WireSwitches.showAll() | Wireframe.swift:547 | portable | expect [true x5] |
| 6 | CameraWireframeChecks 522 | WireMulti.faces(nil, extra: nil) | Wireframe.swift:573 (generic) | portable | WireMulti.faces(nil as CameraHelperIPC.FaceRect?, extra: nil) |
| 7 | CameraWireframeChecks 635-637 | ThreeDDiskLine.format | not in the packet | needs-file | left as written, marker comment at 633-634 |
| 8 | CameraPipChecks 9-13 | CameraPipFormat.header/headerBytes/parse | not in the packet | needs-file | none until the declaring file is seen |
| 9 | CameraPipChecks 17-22 | CameraPipFormat.header/parse | not in the packet | needs-file | same |
| 10 | CameraPipChecks 26-41 | CameraPipFormat.scaledSize, maxWidth | not in the packet | needs-file | same |
| 11 | CameraPipChecks 45 | CameraPipFormat.frameBytes | not in the packet | needs-file | same |
| 12 | CameraPipChecks 49-54 | CameraPipFormat.defaultFrame | PipLayer.swift:9,33-52 (CameraPipLayout.frame) | portable | CameraPipLayoutChecks.swift (whole file, new): frame(area: visible, corner: 0, aspect: 16/9); width 345.6, height 194.4, maxX = visible.maxX - 16, minY = visible.minY + 16. Remove testWindowStartsAtTheBottomRight from CameraPipChecks.swift |
| 13 | CameraPipChecks 58 | CameraPipFormat.minInterval | not in the packet | needs-file | same as 8 |
| 14 | CameraPipChecks 62-85 | CameraPipServer start/stop/onFrame | not in the packet | darwin-only | uses Darwin.socket, sin_len; stays in CameraPipChecks.swift on the Mac side. Also needs the declaring file |

Not stale but Darwin-only (1): CameraWireframeChecks testPoseAxesUseTheSpineTrafficColours (lines 146-151). WirePoseRole.color is NSColor (Wireframe.swift:63) and the test reads SpineTrafficColors.poseGrey.whiteComponent. SpineTrafficColors is not in the packet. Mac only, no text change.

Class totals: portable = #1-6, #12 (7 stale) + 60 not-stale Wireframe checks = 67. needs-file = #7-#11, #13 = 6. darwin-only = #14 and the colour check = 2. 67 + 6 + 2 = 75.

## Comment-only drift
CameraWireframeChecks line 234 assertion message said "87 points"; the fixture has 75 points. Changed to "75 points" (message text only; the > 100 bound still holds). Not in returns/1ns-9; this is the one difference between returns/1ns-9/CameraWireframeChecks.swift and the file here. The line-92 repair (`leftEye: eye, rightEye: eye)`) and the 10 hunks of 1ns-9 are kept, agreed by 1ns-15.

## Where ThreeDDiskLine, CameraPipFormat, CameraPipServer are declared
Not found. Path and symbol search of snapshots/LATEST/archive/gor with Camera/ excluded (and the hold files and Grain tests excluded) returns no file that names any of the three symbols and no file named after them. No ThreeDDiskLine anywhere outside Camera/ either. I did not look inside Camera/ as instructed, so the declaring file is probably there (PipLayer.swift:4 and :145 point at Camera/ and CameraPipServer) but that is a guess from the packet text, not a finding. Next step for goreda: grep the three names in Camera/ on the Mac side, and send the declaring files.

## Files returned (whole)
See sha256 and line counts in the report message. CameraPipChecks.swift is not changed except removal of #12, which I did not do here; the packet copy stays as it is (7 checks) and goreda deletes testWindowStartsAtTheBottomRight when integrating. 
