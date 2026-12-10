# 1ns-191 standalone harness for LabMarginOracle (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Product: Sources/GorAVPlaybackCore/LabMarginOracle.swift (331 lines).
Grep of the d323efd5 tree: no test target references LabMargin and no
caller exists in Sources (additive consumer seam); the card's statement
holds. No caller section to report beyond this.
Files: main.swift (35 checks, check(name, ok) style, TOTAL line),
Package.diff (adds executable target lab-margin-oracle-tests after
seek-pacing-tests, Package.swift:140; test wiring, judgment call named).
Frames are invented .rgbf files written to NSTemporaryDirectory at run
time. NOT_RUN (no Swift toolchain); prerequisite: in2 run on the desk.
Checks read these product file:lines:
- M1 version :15. M2-M5 PQ EOTF/OETF incl. clamp and zero :56-70.
- M6-M9 deItp I/Ct/Cp weights :90-95. M10-M12 LMS matrix :30-35, :72-78.
- M13-M16 normalize full/narrow, black/white, below-black clamp :169-177.
- M17 valid .rgbf read :105-167. Refusals: M18 bad magic :122-124, M19
  primaries :142-144, M20 transfer :145-147, M21 range :148, M22 truncated
  payload :151-153, M23 trailing bytes :154-156, M24 code over bitdepth
  :162-165, M25 bitdepth :45, :141.
- M26-M29 identical compare PASS, zero margins, PSNR inf -> nil :202-263.
- M30-M31 black vs white FAIL; dE is 720*(1-q) with q = pqOetf(0) > 0
  (:66-70), so the check pins the (719, 720] band, not exactly 720.
- M32 size mismatch REJECT :215-219. M33 color metadata REJECT :220-224.
- M34 unreadable file REJECT :205-214. M35 selftest 20 vectors :290-330.
Every check is a behavior expectation derived from the source, not from a
run. All checks NOT_RUN; prerequisite: a Swift toolchain on the desk.
