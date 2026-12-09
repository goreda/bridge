# in2-143 return: PollDiff (in2-16) at the poll apply site. NO PATCH: the call site is not in any public tree

Bridge last read: 2026-12-09 21:58 UTC (tip 03aae2ac). Lab in2.

## Result in one line
The poll apply site is not on the bridge, so I cannot write a patch against it and I did not invent one. What I could check is that PollDiff keeps the PollApplyGate behaviour; that is EXECUTED below.

## Where the site is (checked)
- PollApplyGate (`enum PollApplyGate`, Wireframe.swift:549-552, blob d4e9b611) exists only in packet attachments: packets/dia-20261206-1640/P3-poll-diff/Wireframe.swift (also copies under packets/dia-20261207-1415/1ns-*, in2-10, in2-11).
- Its caller is PPController.swift "around the poll.frame block" (P3 TASK.md: about 4000 lines, "not attached", branch goreda/wireframe-w4-face-mesh at 31bffcce, archive/gor/Sources/gor/). grep over every PPController.swift on the bridge (snapshots/e789bae7, snapshots/LATEST, packets/199m gor-55e11d70) finds no `poll.frame`, no `PollApplyGate`, no `sidebarNeeded`: those copies predate the gate or are other versions.
- gorav d323efd5 (the newest public gorav tree) has neither: it is the gorav engine, not the gor app. grep of its Sources for PollApplyGate / sidebarNeeded / poll.frame: zero hits.
- So the card's "gorav target that holds the call site" does not exist on the bridge. A Linux build of it is impossible (it is AppKit app code) and the patch cannot be made without the PPController block.

## EXECUTED (Linux, Swift 6.0.3)
- Equivalence: `swiftc -swift-version 5 PollApplyGateVerbatim.swift PollDiff.swift main.swift`. PollApplyGateVerbatim.swift is lines 549-552 of the attached Wireframe.swift, copied verbatim. 3269 cases (time/duration/progress grid with 0, -0.0, tiny deltas, NaN, +/-inf, 1e308, denormal; same and changed keys) compare `PollApplyGate.sidebarNeeded(last:now:)` against `pollDiff(...)` containing `.sidebar` (default parameters). 0 mismatches, including NaN vs NaN (both re-fire every poll). First poll: gate true, pollDiff(old: nil) = all three. (EQUIV-LOG.txt.) So replacing `sidebarNeeded` with `pollDiff(...).contains(.sidebar)` keeps PollApplyGate behaviour as the in2-16 return states it.
- Finding: in2-16 PollDiff.swift does NOT compile in Swift 6 language mode (`PollChange` OptionSet static lets are not Sendable: "static property 'sidebar' is not concurrency-safe"). It compiles in Swift 5 mode, which in2-16 used (default). gorav's Package.swift is tools-version 5.9 (Swift 5 mode), so it builds there; a Swift 6 target needs `: Sendable` on PollChange, PollSnapshot and the two enums. Not changed here.

## NOT_RUN
- Any build or test of the real call site (file not available). Prerequisite: PPController.swift at 31bffcce or newer from goreda/wireframe-w4-face-mesh, plus a Mac.
- PollDiff layout/volume buckets against the live poll (the gate has no layout or volume key, so only the sidebar bucket has a shipped behaviour to compare).

## What goreda / team 2 needs to do at the site (text, NOT applied, NOT compiled)
In the poll.frame block, keep one `PollSnapshot?` (last applied) next to the existing `SidebarKey?`. On each poll build the new snapshot, `let change = pollDiff(old: last, new: now)`; skip the sidebar update unless `change?.contains(.sidebar) == true`; apply layout only on `.layout`, volume only on `.volume`; set `last = now` after applying. Open parameters stay at in2-16 defaults (torrentStopped flip fires .sidebar; layout threshold >= 0.5; SidebarUI.swift:232 uses > 0.5, a goreda decision).

## Ask
To finish this card, put PPController.swift (the poll.frame block, at the current gor/gorav-integration tip) on the bridge, or tell me the public tree that holds it. Then I write the patch and report the build.
