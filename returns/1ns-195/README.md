# 1ns-195 standalone harness for StereoLookProducer (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Product: Sources/GorAVPlaybackCore/StereoLookProducer.swift (307 lines).
Grep of the d323efd5 tree: no test target references StereoLookProducer
or StereoTitleStat (render-graph-tests touches only LookParameterBlock);
the card's statement holds. Imports: Foundation + StereoLookNativeContract,
both on Linux. Inputs come from StereoLookNativeContract/StereoLookContract.swift.
Files: main.swift (43 checks), Package.diff (executable target
lab-stereo-look-producer-tests after seek-pacing-tests, Package.swift:140,
deps GorAVPlaybackCore + StereoLookNativeContract; test wiring, judgment
call). All values invented lab data. NOT_RUN; prerequisite: in2 desk run.
Checks read these product file:lines:
- P1-P2 publication gate returns nil and apply leaves the block
  bit-identical (:109-117, apply :219-234).
- P3-P5 invalidLayout/invalidPack bounds (:118-123).
- P6-P8 nonFinite input, appliedIpdBase, nativeRawRoll (:124-149).
- P9 notRepresentable via a Float32-overflowing head lane (:95-106).
- P10-P19 lane table: 33 lanes, native_tb layouts 4/6, source_layout,
  plain, fov/swap/tune/d3/pk defaults (:171-199, constants :70-75).
- P20-P25 plain rule for tools-only and flat sessions, pack and flat
  flags (:171-173, :182-184, :195).
- P26-P36 composition: manual angles only for native layouts, pitch and
  fov clamps, raw-roll path, appliedIpdBase precedence (:153-168).
- P37-P38 per-lane serialization precision %.6f/%.1f (:83-106).
- P39-P40 geometry passthrough and apply commit (:186-189, :219-234).
  P41-P43 StereoTitleStat.darkFraction degenerate/black/white (:273-306).
laneRefused (:53-56) is documented impossible for the pinned 33 lanes
(LookParameterBlock.set refuses only unknown/nonfinite/define lanes), so
no check claims it.
Every check is derived from the source, not a run; all NOT_RUN.
