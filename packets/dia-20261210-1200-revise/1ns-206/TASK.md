# 1ns-206 REVISE: the same two call sites do not compile

Issued by goreda 2026-12-10 12:15 +03, block dia-20261210-1150 B4c. Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150.

Card: 1ns-206, embeddedfonts=no typed refusal. The card stays open. The ops host build failed with the same two errors as 1ns-203, on the same file, because 1ns-206 chains on 1ns-203 (log: returns/1ns-206/HOST-RUN-20261210.log, build_exit=1):

    Sources/GorAVSubtitles/SubtitleAutoLoad.swift:152:77: error: extra argument in call
    Sources/GorAVSubtitles/SubtitleAutoLoad.swift:157:92: error: extra argument in call

Required fix, the same two lines:

    isLoadableFile(joinedPath([dir, $0]))
    isLoadableFile(joinedPath([dir, name, $0]))

`joinedPath` takes one array argument (:98). The 1ns-206 addition itself, `fontAttachments(_:embeddedFonts:)`, is not implicated: it is pure, it echoes attachment names only, and it never touches a path.

Done: the changed file compiles on Linux and the host prints its full PASS line (ALL_CHECKS_PASS, exit 0) through goreda's ops host, with the six font checks among them.

Rules: touch only the named product file and the host or test block. No Package.swift change, no Metal, no AppKit, no new dependency, no network. No private tree path in the return; name modules and symbols only. Secret scan clean.
Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.
Return: returns/1ns-206/ with the whole changed file, the host or test block, the run status, and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.
