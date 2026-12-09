# REPORT 1ns-170: in2-57 embedded cue decoder checks ported into cue-output-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-170/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92). The card's anchor 81400b46 is the architect's private read, not on the bridge; port built against the public tip.

## (a) Target named
cue-output-tests (Package.swift: .executableTarget "cue-output-tests", deps GorAVSubtitles + GorAVPlaybackCore, path Sources/cue-output-tests, no sources pin, main.swift host). The decoder wraps Matroska-style packets into synthetic documents and runs the product ASSParser/SRTParser/VTTParser (GorAVSubtitles), emitting CueOutputEvent values; cue-output-tests is the existing target that already exercises exactly those cue types and parsers. The pinned alternative, subtitle-ass-tests, has a sources pin (["ASSTests.swift"]), so adding a file there would need a manifest edit; cue-output-tests needs none. Judgment call, flagged.

## (b) Port, whole files, no product file changes
Lineage (stated, not silently merged): the card names the in2-57 checks; inputs in2-60 and in2-65 are the later desk-reviewed revisions of the same decoder and suite (55 -> 101 -> 129 -> 144 checks; in2-65 = in2-64 plus the F6 trim fix, g1-g9). The port carries the CURRENT revision, in2-65; the in2-57 checks are a subset of it, unchanged.
- EmbeddedCuePacket.swift: the module under test, from returns/in2-65, with exactly ONE added line: import GorAVSubtitles. Reason: in2tinct's host compiled the file as part of a GorAVSubtitles module, so it needed no import; as a cue-output-tests source it must import the module itself. Everything else byte-identical (diff printed in EXECUTED-LOG). When goreda lands the file in Sources/GorAVSubtitles (in2-57's integration note), the target copy is deleted and the port keeps working through the existing import.
- EmbeddedCuePortChecks.swift: the 144 checks of returns/in2-65/EmbeddedCuePacketTests.swift wrapped as enum EmbeddedCuePortChecks.run(). The source host's check(name, ok) has the same signature as the target's, so after removing the local harness every one of the 127 call sites (144 checks with the loops) binds to the target's check unchanged; PASS lines print as before, failures bump the target's counter. The source host's TOTAL/exit tail is removed; the target's summary and exit cover the port.
- cue-output-tests-main.swift: the target's existing main.swift, whole, with a 2-line insert before the fixture-row packs: EmbeddedCuePortChecks.run().

## (c) Linux vs macOS
All 144 checks are pure Foundation text parsing: Linux. None needs macOS. NOT_RUN (unchanged from the source returns): real FFmpeg-fed packets, real demuxer comparison.

## Execution status
swift build/test: NOT_RUN (prerequisite: Swift toolchain; none on this machine). The carried files differ from in2tinct's executed set (log-swift5/6.txt: 144 PASS, 0 FAIL, their label) by exactly the one import line and the harness removal, both printed in EXECUTED-LOG. The product parsers at LATEST carry the same sha256 in2-57 pinned (a8153e1a copies; verified by in2-57's INPUT-SHA256S.txt, re-read here).

Files: EmbeddedCuePacket.swift, EmbeddedCuePortChecks.swift, cue-output-tests-main.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
