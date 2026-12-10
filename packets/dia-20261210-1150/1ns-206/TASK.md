# 1ns-206 SubtitleAutoLoad: embeddedfonts=no refuses the film's attached fonts

Issued by goreda 2026-12-10 11:45 +03, block dia-20261210-1150 B4. Base: goreda/gorav main b2521a2 (LEDGER read at that commit). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150.

LEDGER row: `CONF-global-embeddedfonts` (state none in the 61-row M1 gate set), "mpv.conf [global] embeddedfonts=no"; gor call site from the LEDGER row.

Deliverable: the module change plus a pure test-first host (Foundation types only, no AppKit, no I/O).

Item: The row turns attached fonts off. Implement the policy in the discovery module: with `embeddedfonts=no`, font attachments named by the subtitle stream are reported as refused with a typed reason, and the caller gets no font paths; with yes, they are returned. No font is ever read from a path outside the film's own attachments.

Done: the host below compiles and passes on Linux; 1ns has no Swift toolchain, so label your own run NOT_RUN with that prerequisite and goreda or in2 runs it. Paste the host and the case list.

Rules: touch only `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` and the host you add under `Tests/`. No Package.swift change, no Metal, no AppKit, no new dependency, no network. No private tree path in the return; name modules and symbols only. Secret scan clean.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-206/ with the whole changed file, the test or host, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.
