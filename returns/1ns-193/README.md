# 1ns-193 standalone harness for LabMusicMode (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Product: Sources/GorAVPlaybackCore/LabMusicMode.swift (93 lines).
Grep of the d323efd5 tree: no test target references LabMusic* and no
caller exists in Sources (additive seam); the card's statement holds.
Imports: none beyond the Swift standard library, nothing Linux-missing.
Files: main.swift (16 checks, check(name, ok) style, TOTAL line),
Package.diff (executable target lab-music-mode-tests after
seek-pacing-tests, Package.swift:140; test wiring, judgment call named).
All inventory numbers are invented lab data. NOT_RUN (no Swift
toolchain); prerequisite: in2 run on the desk.
Checks read these product file:lines:
- M1 default video presentation (:204-213, :257-260).
- M2-M7 every input combination of the evaluate precedence: audio+video,
  audio-only music rule, silence without video, video-only (:250-260).
- M4-M5 background handling: audioOnly -> blackNoArt, video -> video,
  artworkAvailable always false (:261, :209, header :178-183).
- M8-M11 explicit toggle wins over every inventory state and toggling
  off restores the inventory rule (:251-253, :239).
- M12 negative inventory inputs clamped to zero (:243-246).
- M13-M15 reset clears the inventory, bumps sessionGeneration and keeps
  the explicit toggle (:232-236).
- M16 the attached-picture exclusion is the caller's input: a zero
  non-attached count with audio present classifies as music (:185-188,
  :243-246).
Every check is derived from the source, not a run; all NOT_RUN.
