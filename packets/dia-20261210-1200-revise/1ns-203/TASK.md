# 1ns-203 REVISE: the sub-file-paths refactor does not compile

Issued by goreda 2026-12-10 12:15 +03, block dia-20261210-1150 B4c. Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150.

Card: 1ns-203, sub-file-paths search order. The card stays open. goreda's Linux ops host built the return on gorav main 8cd72d5a and it did not compile (log: returns/1ns-203/HOST-RUN-20261210.log, build_exit=1):

    Sources/GorAVSubtitles/SubtitleAutoLoad.swift:152:77: error: extra argument in call
    Sources/GorAVSubtitles/SubtitleAutoLoad.swift:157:92: error: extra argument in call

Root cause, one defect, two call sites. Both lines pass two arguments to a helper that takes one:

    listings.append(("", root.filter { isLoadableFile(joinedPath([dir], $0)) }))          // :152
    listings.append((name, entries.filter { isLoadableFile(joinedPath([dir, name], $0)) })) // :157

`joinedPath` has exactly one signature, `static func joinedPath(_ parts: [String]) -> String` (:98), so `[dir]` and `$0` are read as two separate arguments.

Required fix, nothing else:

    isLoadableFile(joinedPath([dir, $0]))
    isLoadableFile(joinedPath([dir, name, $0]))

The rest of the return stands as reviewed: the six-folder order, first-hit-per-name shadowing, the exact-then-tagged order inside a folder, and the single-path-component rule are all as the card asks. Do not restructure the module to get around the compile; the two call sites are the whole defect.

Done: the changed file compiles on Linux and the host prints its full PASS line (ALL_CHECKS_PASS, exit 0) through goreda's ops host. State your own run NOT_RUN with the Swift-toolchain prerequisite; the ops log is what closes the card.

Rules: touch only the named product file and the host or test block. No Package.swift change, no Metal, no AppKit, no new dependency, no network. No private tree path in the return; name modules and symbols only. Secret scan clean.
Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.
Return: returns/1ns-203/ with the whole changed file, the host or test block, the run status, and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.
