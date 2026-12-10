# in2-167 HostTransform: the pixel rect must agree with the rendered quad for fill and crop

Issued by goreda 2026-12-10 11:40 +03, block dia-20261210-0100 C5. Base: goreda/gorav main 3bfae06 (tree read at 529a72b6). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100.

Why this card exists: the renderer's quad and the host's on-screen rect are two oracles over the same geometry, and they have drifted. `Sources/GorAVPlaybackCore/HostTransform.swift` computes the on-screen rect in `effectiveVideoRect` with aspect-fit, zoom and pan only: it takes drawable size, frame size and a `HostTransform`, and nothing else. The quad geometry lives in `Sources/GorAVPlaybackCore/StageGeometry.swift` (`StageGeometry.quad(uniforms:drawableWidth:drawableHeight:)`) and already carries a fit mode (`FrameUniformABI.FitID` in `Sources/GorAVPlaybackCore/FrameUniformABI.swift`: .fit/.fill/.stretch/.unset) and a crop window (`cropX`, `cropY`, `cropW`, `cropH`). `Sources/hosttransform-tests/main.swift` cross-checks the two (X1-X3, `crossCheck`) for fit only. So a host that renders `.fill` or a crop gets a rect from `effectiveVideoRect` that does not match the quad it draws.

Symbols checked on main by the desk (2026-12-10 11:37, repository read at ref main): HostTransform.swift, StageGeometry.swift, FrameUniformABI.swift and Sources/hosttransform-tests/main.swift all exist; `effectiveVideoRect` on main still has no fit and no crop parameter (no `crop` or `fitMode` occurrence in HostTransform.swift); FrameUniformABI.swift carries `FitID` and `cropX`. No line number is used on this card.

Item: change `Sources/GorAVPlaybackCore/HostTransform.swift` so the pixel rect comes from the same geometry as the quad.

- `effectiveVideoRect` and `effectiveVideoGeometry` take the fit mode and the crop window as new parameters that default to `.fit` and to no crop, so every existing call site returns exactly what it returns today.
- Fill keeps the source aspect and covers the drawable; stretch fills it; a crop window fits the cropped region and reports the rect of the cropped picture on screen.
- One definition, not two: the pixel rect must be derived from the same fit/crop geometry the quad uses, and the file must not grow a second copy of the fit rules.

Done: on Linux, `swift build` and `swift run hosttransform-tests` both green, with new checks that convert the `StageGeometry.quad` vertices to pixels for `.fill`, `.stretch` and two crop windows and compare them to `effectiveVideoRect` within 1e-2 px (the tolerance the existing `crossCheck` uses), and with the existing X1-X3, Q1-Q7, R1-R4, G1-G2 and N6 checks unchanged and still passing. Paste the run log.

Rules: `HostTransform.swift` plus its test file `Sources/hosttransform-tests/main.swift`. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O. Defaults stay fit and no crop; do not invent a behaviour for `.unset` (the existing N6 check pins it as fit). If the same geometry cannot be shared without touching a file outside these two, stop and say which file and why instead of copying it. Secret scan clean, no private tree path in the return.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-167/ with the whole changed file, the changed test file, the run log, and every claim labelled EXECUTED or NOT_RUN with its prerequisite. Platform: Linux, Swift 6.0.3.
