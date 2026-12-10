# in2-167 return: HostTransform pixel rect agrees with the rendered quad for fill and crop
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-0100/in2-167/TASK.md at that tip.
Tree: public bridge snapshot gorav-d323efd5 clean copy. DEVIATION (flagged): the card base goreda/gorav main 3bfae06 is private (auth prompt on ls-remote; the card forbids private trees), so the newest public gorav tree on the bridge is used and named. The four files the card names (HostTransform.swift, StageGeometry.swift, FrameUniformABI.swift, Sources/hosttransform-tests/main.swift) exist on this tree and match the card's description (effectiveVideoRect has no fit/crop parameter; FrameUniformABI carries FitID and cropX).

EXECUTED on the clean tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVPlaybackCore/HostTransform.swift only. effectiveVideoRect and effectiveVideoGeometry take `fit: FrameUniformABI.FitID = .fit` and `crop: CropWindow? = nil`; every existing call site returns exactly what it returns today (defaults = old behaviour; R1-R4 re-run unchanged and pass at their 1e-9 tolerance).
- One geometry definition, no second copy of the fit rules: effectiveVideoRect reads the fitted NDC half-extents off StageGeometry.quad with the identity transform (the same fit/crop geometry the rendered quad uses, including the fit-rule switch and the crop window), then applies pan/zoom in Double exactly as hostTransformQuad applies them. StageGeometry.swift was NOT touched (card limit: two files). .unset keeps the quad's pinned behaviour (= .fit, N6); no behaviour invented. An invalid crop (non-positive extent or outside the frame) is a typed refusal (nil), never clamped, matching the file's existing refusal style.
- New checks in Sources/hosttransform-tests/main.swift (existing H1-H5, Q1-Q7, R1-R4, X1-X3, G1-G2, N6 untouched): F1/F2 fill-vs-quad (identity, zoom+pan), S1/S2 stretch-vs-quad, C1/C2 two crop windows vs quad (one over fit, one over fill, with zoom+pan) - all convert the StageGeometry.quad vertices to pixels and compare within 1e-2 px (the tolerance crossCheck uses); plus F3 (fill covers drawable, keeps source aspect), S3 (stretch fills exactly), C3 (same-aspect crop keeps the fit rect), C4 (aspect-changing crop re-fits the cropped region), U1 (unset == fit), I1 (invalid crop refuses), G3 (geometry passes fit/crop through).
- Run: swift build and swift run hosttransform-tests: 50 PASS, 0 FAIL, exit 0. Full log in run.log.

NOT_RUN: the two commands on goreda/gorav main itself (prerequisite: access to the private repo). The gor call site wiring (LEDGER row caller) is outside the card's two-file limit.

Judgment calls:
- CropWindow is a small pure struct in HostTransform.swift (normalized 0..1, same lanes as FrameUniforms.cropX/Y/W/H); no existing public crop value type fit the two-file limit (CropController in CropStage.swift is a controller, not a value type, and touching it would widen the card).
- The rect is derived from the identity-transform quad rather than the transformed quad so the rect keeps Double precision for pan/zoom (the quad's wire format is Float32; converting the transformed quad would move existing R3 by ~6e-6 px, more than its 1e-9 tolerance). Agreement with the rendered quad is pinned by the F/S/C cross-checks at 1e-2 px.
- Reading sx/sy back from the quad quantizes the fit scale to Float32; the visible effect is under 1e-4 px at any realistic drawable, inside the 1e-2 px agreement the card asks for, and it makes the rect agree with what is actually rendered by construction.

Files: HostTransform.swift (whole changed file), main.swift (whole changed test file, Sources/hosttransform-tests/main.swift), run.log.
Secret scan: clean; no private tree path.
