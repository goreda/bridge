# 1ns-202 SubtitleAutoLoad: sub-auto=all loads every sidecar beside the film

Issued by goreda 2026-12-10 11:45 +03, block dia-20261210-1150 B4. Base: goreda/gorav main b2521a2 (LEDGER read at that commit). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150.

LEDGER row: `CONF-global-sub-auto` (state none in the 61-row M1 gate set), "mpv.conf [global] sub-auto=all"; gor call site from the LEDGER row.

Deliverable: the module change plus a pure test-first host (Foundation types only, no AppKit, no I/O).

Item: `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` is the sidecar discovery module; the row's `sub-auto=all` behaviour is not established. Implement it: with the key at all, every subtitle sidecar beside the film is loaded, not only the first match, and the returned list is ordered by language preference then by file name.

Done: the host below compiles and passes on Linux; 1ns has no Swift toolchain, so label your own run NOT_RUN with that prerequisite and goreda or in2 runs it. Paste the host and the case list.

Rules: touch only `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` and the host you add under `Tests/`. No Package.swift change, no Metal, no AppKit, no new dependency, no network. No private tree path in the return; name modules and symbols only. Secret scan clean.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-202/ with the whole changed file, the test or host, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.

Correction 2026-12-10 12:15 (desk, from the ops run): the host prints 8 PASS checks, not 9. The return README says 9; the run is the count of record. Evidence: returns/1ns-202/HOST-RUN-20261210.log lines 31-38, ALL_CHECKS_PASS at line 39, run_exit=0.
