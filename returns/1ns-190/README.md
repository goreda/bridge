# 1ns-190 standalone harness for LabVobSubDecoder (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Product: Sources/GorAVPlaybackCore/LabVobSubDecoder.swift (395 lines).
Grep of the d323efd5 tree: no test target references LabVobSub* and no
caller exists in Sources (additive consumer seam); the card's statement
holds. No caller section to report beyond this.
Files: main.swift (26 checks, check(name, ok) style, TOTAL line),
Package.diff (adds executable target lab-vobsub-decoder-tests after
seek-pacing-tests, Package.swift:140; test wiring, judgment call named).
All IDX/palette/PS/SPU bytes are invented lab data. NOT_RUN (no Swift
toolchain on this machine); prerequisite: in2 run on the desk.
Checks read these product file:lines:
- V1-V3 frameSize nil/set: :64-67, :126-127.
- V2, V4-V8 loadIdx parse and refusals: size :120-128, palette :129-138,
  timestamp/filepos :139-148, .idx guard :150, maxDim :33, parseTs :74-91.
- V9-V10 .arg index guard: :312.
- V11-V12 .io reader paths: readAt :156-161, PS walk guards :175-193.
- V13-V18 happy bitmap: defaults :327-331, control :248-303 (duration
  :263), clipping :336-341, RLE field :222-244, RGBA build :360-372,
  bitmap fields :373-380, palette :134.
- V19-V20 truncated SPU: :200-202, :320-321, :345-346.
- V21 evClippedX via SET_DAREA: :281-287, :339.
- V22 evForced (FSTA_DSP): :268, :378. V23 evBadCtrl: :295, :298.
- V24-V26 decodeRange window and IDX order: :383-393.
Every check is a behavior expectation derived from the source, not from a
run. All checks NOT_RUN; prerequisite: a Swift toolchain on the desk.
