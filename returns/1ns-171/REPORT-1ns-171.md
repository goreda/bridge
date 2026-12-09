# REPORT 1ns-171: in2-58 yt-dlp process test host ported into remote-source-tests. Lab: 1ns.
Card: packets/dia-20261207-1415/1ns-171/TASK.md. Base: bridge main 03aae2ac; gorav public snapshot snapshots/LATEST (source_commit 07091c9c06f7d036f8776d18458429a947b70b92). The card's anchor 81400b46 is the architect's private read, not on the bridge; port built against the public tip. YtdlpProcessSource.swift (123 lines, sha256 cf2f1c3c...) and LabYtdlpAdapter.swift (243 lines, sha256 dc04b472...) are present at snapshots/LATEST with the same hashes in2-58 pinned (verified via SNAPSHOT-MANIFEST.json).

## (a) Target named
remote-source-tests (Package.swift: .executableTarget "remote-source-tests", path Sources/remote-source-tests, no sources pin, main.swift host, Linux witness style). It is the remote-source witness (URL redaction, option summaries, live http open with typed refusals); yt-dlp resolution is the product's other remote-source path, so the checks belong here. Judgment call, flagged. Alternative considered: live-control-tests already imports GorAVPlaybackCore but is the lua live-control witness, off-topic.

## (b) Port, whole files, no product file changes
- YtdlpProcessPortChecks.swift: the 70 checks of returns/in2-58/main.swift (65 call sites; the classification table loop produces 6) wrapped as enum YtdlpProcessPortChecks.run(), verdicts through the target's check(name, ok[, info]). The fake-extractor machinery (temp-dir sh scripts, argv/stdin probes, /proc liveness, process-group kill checks) is kept verbatim. Unlike the in2-58 host, which COMPILED the two product files into its module, the port reaches them by `import GorAVPlaybackCore`, i.e. it tests the product module, not a copy.
- remote-source-tests-main.swift: the target's existing main.swift, whole, with ONE added call before teardown: YtdlpProcessPortChecks.run().
- Package.swift: whole file, ONE manifest edit, flagged: remote-source-tests gains the "GorAVPlaybackCore" dependency (diff in EXECUTED-LOG). Needed because YtdlpProcessSource lives in GorAVPlaybackCore and no existing remote-side target imports it. This is test wiring, not a product source change; if the desk counts Package.swift as product, the alternative is a new target (which the card rules out).
- The port keeps the host's Linux-only shape: the body sits under #if os(Linux); on other platforms run() prints the same NOT_RUN line as the source host.

## (c) Linux vs macOS
All 70 checks are Linux (the process host is #if os(Linux); prerequisites /bin/sh, sleep, /proc). macOS: nothing added; the run prints NOT_RUN there, matching the source host's own behaviour (its #else branch also only prints NOT_RUN).

## Execution status
swift build/test: NOT_RUN (prerequisite: Swift toolchain; none on this machine). One-for-one text transformation of in2-58's host (in2tinct's logs log-swift5/6.txt: 70 checks ALL PASS twice, their label). NOT_RUN per the source host for the six tokens a fake cannot reach (pipe_failed, spawn_actions, spawn_attributes, spawn_setup, allocation, pipe_read) and process_platform_unavailable (non-Linux build), unchanged.

Files: YtdlpProcessPortChecks.swift, remote-source-tests-main.swift, Package.swift. sha256s in SHA256SUMS. No push. Public snapshot files only.
