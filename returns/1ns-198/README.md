# 1ns-198 standalone harness for PhotonSharpRuntime (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Product: Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift (142 lines).
Dependency check per the card: the file imports Foundation only and
references no other project type; it does NOT pull in any grain file,
Sensing or Eyes, so the hold is not touched. Note for the desk: its one
composing caller, PhotonPresenterProducer.swift:19, also touches
PhotonGrain* (held); this harness deliberately covers PhotonSharpRuntime
alone and never opens that path. Other caller: PhotonSceneFeed.swift:21
(extension). Grep: no test target references PhotonSharp*; claim holds.
Files: main.swift (40 checks), Package.diff (executable target
lab-photon-sharp-tests after seek-pacing-tests, Package.swift:140; test
wiring, judgment call). All values invented. NOT_RUN; in2 desk run.
Checks read these product file:lines:
- R1-R2 defaults (:30-46). R3-R5 invalidTime on feed and command (:52,
  :78, :105). R6-R8 invalidValue on command value and feed fields
  (:106, :79-81). R9-R12 invalidRaster and nil-allowed (:53-55).
- R13-R14 unknown command false; value-less known command true (:124,
  :111). R15-R18 fileLoaded/setTarget/toggle lifecycle (:64-75, :108).
- R19-R27 parameter bounds: factor step and clamp, algo clamp/floor/
  cycle/wrap, halo/texture/fine/medium/coarse/content-adapt/temporal
  (:109-123).
- R28-R33 multiplier: no raster 1, sqrt ratio, 1080/sub-1080/sub-720
  caps, adaptive off (:57-63).
- R34-R37 parameters payload: -1 peak without a feed, disabled runtime
  skips smoothing (AMOUNT stays at the fileLoaded 0.78), feed lanes,
  enabled smoothing band (:92-101, :130-141).
- R38-R39 manual noise gate holds 20 s then expires (:85, :114).
- R40 band-active lanes (:140).
Every check is derived from the source, not a run; all NOT_RUN.
