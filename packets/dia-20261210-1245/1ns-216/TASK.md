# 1ns-216 LaunchAudioState: the stored default volume maps to the launch volume as a pure, tested rule

Issued by goreda 2026-12-10 12:57 +03, block dia-20261210-1245 B5. Base: goreda/gorav main 5cb5d9a, read 2026-12-10 12:55 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `LAUNCH-volume` (state none in the M1 gate set), "mpv launch option --volume=\(Int(PPController.defaultVolume * 100))"; gor call site from the LEDGER row, AppDelegate.swift:1281.

Test target: `Sources/embedded-volume-tests`, target `embedded-volume-tests` (exists on gorav main and builds on Linux; add cases to `main.swift`, no new target needed).

Item:
- The launch volume today is a multiplication written at the AppKit call site: stored default (0...1) times 100, truncated to Int. Make that rule a pure function on `LaunchAudioState`: the stored default in, the launch volume percent out, with a typed outcome that says which branch happened: exact, clamped, or refused-invalid.
- Validation: a non-finite default is refused. A finite default inside 0...1 maps exactly. A finite default outside 0...1 is clamped to the bound and reported as clamped, never trapped and never silently accepted.
- State the rounding rule in a comment and pin it with a case: the percent is carried as the product (no rounding), and any integer form is display only. Do not invent a unit the mpv manual does not name; if the manual's unit for `--volume` is ambiguous, return BLOCKED_INPUT naming the key.
- The AppKit call site becomes one line that reads this function's result. That file is in the gor repository and is not in this packet: name the exact one-line replacement in the return, label it NOT_RUN (macOS), and do not edit any app file.

Done: on Linux, `swift build` and `swift run embedded-volume-tests` both green, with cases: 0 gives 0; 1 gives 100; 0.5 gives 50; 0.999 gives the product without rounding; 1.2 clamps to the upper bound and reports clamped; -0.1 clamps to the lower bound and reports clamped; NaN and infinity are refused; every existing case in the target unchanged and still passing. Paste the run log.

Rules: touch only `Sources/GorAVPlaybackCore/EmbeddedVolumeState.swift` and `Sources/embedded-volume-tests/main.swift`. No Package.swift change, no AppKit, no AudioUnit, no new dependency, no I/O, no network. The function is pure: the sink stays a closure parameter where the file already takes one. If the change cannot be made without a file outside these two, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh. The app-side one-liner is proposed in the return, not landed by this card.

Return: returns/1ns-216/ with the whole changed file, the changed test file, the run log, the one-line call-site replacement labelled NOT_RUN (macOS), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
