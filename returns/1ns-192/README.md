# 1ns-192 standalone harness for LabStereoResolver (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Product: Sources/GorAVPlaybackCore/LabStereoResolver.swift (171 lines).
Grep of the d323efd5 tree: no test target references LabStereo* and no
caller exists in Sources (additive seam); the card's statement holds.
Imports: none beyond the Swift standard library, nothing Linux-missing.
Files: main.swift (44 checks, check(name, ok) style, TOTAL line),
Package.diff (executable target lab-stereo-resolver-tests after
seek-pacing-tests, Package.swift:140; test wiring, judgment call named).
All observations are invented lab data. NOT_RUN (no Swift toolchain);
prerequisite: in2 run on the desk.
Checks read these product file:lines:
- S1-S3 mono ignores eye (:102-103). S4-S6 all seven stereo layouts x
  leftFirst/rightFirst/nil (:104-109).
- S7-S10 projection words flat/equirect/cubemap/mesh (:113-118); vr180
  stays unreachable per the header (:20-22).
- S11 empty input (:125-127). S12-S15 pinned precedence codecSEI >
  containerSideData > trackMetadata (:96-97, :130-146) with typed
  conflict rows (:137-141).
- S16 agreeing tiers produce no conflict (:137-141).
- S17-S18 stereo without explicit eye is never guessed, preserved as an
  eyeOrder unknown (:132-135, :13-15).
- S19 layout and eye are never combined across tiers (:71-73).
- S20 a lower mappable tier fills when the higher tier is unmappable
  (:130-146). S21-S22 same for projection (:148-156).
- S23 projection conflict (:157-161).
- S24-S25 parser-carried unknowns pass through verbatim in pinned tier
  order (:168).
Every check is derived from the source, not a run; all NOT_RUN.
