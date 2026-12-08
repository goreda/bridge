# B4-REVIEW-R2 (row 1ns-50). Lab: 1ns. Read-only. Revises 1ns-47.

Labels: EXECUTED = grep, sed, cat, wc, find, sha256sum run on a Linux clone of goreda/bridge (HEAD 99ac858a4eb007d14660b447a4eee01d6abb544c; 9e1d3fa is an ancestor). NOT_RUN = no Swift compile, no tests, no Darwin. No compile claim is made.
Input tree (only one used): H = packets/dia-20261206-1910/in2-5-cont/gorav-headers-48ebddc/ (446 files, leading lines only, no bodies). Held files were not opened (the tree's PhotonGrain*.swift files were excluded from every grep and read).

## (a) File 16, Package.swift. EXECUTED
YES. H/Package.swift:11-12 declares `.executableTarget(name: "open-intent-dispatch-tests", dependencies: ["GorAVPlaybackCore", "GorAVCore"], path: "Tests/OpenIntentDispatch", exclude: ["run-portable.sh"])`. Path is Tests/OpenIntentDispatch. The name appears once in the file (count 1). No `.executable(name: "open-intent-dispatch-tests")` product in the products line (H/Package.swift:9). So a port adding a target of this name, or a Sources/open-intent-dispatch-tests path, would duplicate the target name. A product entry would be new.
Package.swift sha256 cff7effb857e76effedb4bd79e42a846522995b82998138e008c66861ad3bb85.

## (b) Files 14 and 15. EXECUTED
File 14 (open-intent-dispatch-tests/main.swift, Sources/ path): H has no Sources/open-intent-dispatch-tests directory (find on `*open-intent*` returned nothing; Sources has open-url-tests and video-remote-open-tests only). NO at the Sources/ path.
The target path that exists is H/Tests/OpenIntentDispatch/DispatchTests.swift (2 lines: :1 `import Foundation`, :2 `import GorAVCore`). H/Tests/OpenIntentClassification/ClassificationTests.swift also exists (:1-2 same imports). The directory has no main.swift and no DummyView.swift; run-portable.sh (named in the exclude) is not in the headers tree.
File 15 (DummyView.swift): NO file of that name anywhere in H (grep -i DummyView, 0 hits).
NOT_DONE: whether the 48ebddc Tests/OpenIntentDispatch/DispatchTests.swift body is the same as the stand-in's, and whether a real DummyView.swift is absent from the target in the full tree. Missing input: full gorav 48ebddc Tests/OpenIntentDispatch directory (file list plus bodies).

## (c) File 13, openIntentLocal / openIntentRouted declarations. EXECUTED
ZERO declarations visible in H. grep -rn for openIntentLocal and openIntentRouted (excluding held files) returned 0 hits; case-insensitive "openIntent" outside Package.swift also 0 hits.
Related headers present, no declarations in them: H/Sources/GorAVPlaybackCore/OpenIntentDispatch.swift (3 lines, imports only, :1-2) and OpenIntentClassification.swift (5 lines, imports plus a comment at :4-5). H/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift is 51 lines, all header comment (:1-51), no method lines.
NOT_DONE: the declaration lines and file:line of both methods at 48ebddc. Missing input: full bodies of Sources/GorAVPlaybackCore/OpenIntentDispatch.swift and Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift at 48ebddc.
The 1ns-47 stand-in lines (d323efd5: Session :751 and :755, Dispatch :12 and :13) are NOT confirmed or refuted at 48ebddc.

## Needs the full tree (1ns-47 verdicts that stay provisional)
- File 13: CONFLICT (strong, provisional). Duplicate method declarations at 48ebddc unverified (see c).
- File 14: ADDS by path with duplicate target name. The duplicate-name part is now supported at 48ebddc by (a); the "stand-in already has DispatchTests.swift" part is supported by path only (b); body equality still needs the full tree.
- File 15: ADDS by path. Path absence supported at 48ebddc by (b); the target contents need the full tree.
- File 16: CONFLICT. Now settled for the target name and path (a). Remaining part: the port's product entry vs the 48ebddc products line (H/Package.swift:9 has none), settled by (a) for the products line only.
- Files 1-12 and the count (has 4, adds 3, conflict 9): unchanged from 1ns-47, still against d323efd5. Headers hold leading lines only, so bodies, hashes and symbols cannot be checked at 48ebddc. Specifically: 5, 9, 11, 12 (byte identity, e.g. SubtitleTrack.swift), 1, 2 (symbols), 3, 4, 6, 7, 8, 10 (body diffs). The 1ns-47 "path@48eb: yes" claims were taken from the headers tree and stand.
- Count against 48ebddc: NOT_DONE, input missing (full gorav 48ebddc tree, plus the 86f99501 bodies of the port files).

secret scan: clean
