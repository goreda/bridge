# 1ns-197 standalone harness for the StereoLook stage trio (lab 1ns)
Tree: snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (d323efd5).
Products: Sources/GorAVPlaybackCore/StereoLookStageAdapter.swift (120),
StereoLookStageSource.swift (111), StereoLookStageSubmission.swift (149).
Grep of the d323efd5 tree: no test target references these types; the
card's statement holds. Callers: none outside the stereo-look lane files
themselves (composition is Ops-owned; the files are INERT seams).
Imports: Foundation + StereoLookNativeContract, both on Linux.
Files: main.swift (28 checks), Package.diff (executable target
lab-stereo-look-stage-tests after seek-pacing-tests, Package.swift:140;
test wiring, judgment call). FrameKeys are invented strings; host states
invented. NOT_RUN; prerequisite: in2 desk run.
Checks read these product file:lines:
- A1 uninstalled frame refusal (Adapter :84-86). A2 epoch minting
  (:73-77). A3-A5 produced/unchanged/new-frame outcomes (Source
  :200-220). A6-A7 gated frames are never deduped (:137-146, :213).
- A8-A9 producer refusal propagates typed and retry succeeds (Source
  :147-148, :209-214).
- A10-A13 consume refusals staleFrame/staleStageEpoch/staleRevision and
  the matching-triple success (Adapter :94-110).
- A14-A16 invalidate clears the installation and accepted state, and a
  reinstall reproduces instead of answering stale .unchanged (Adapter
  :116-119, Source :226-230).
- S1-S5 submission lifecycle (:74-128): produced installs, unchanged keeps,
  gated clears and rebinds, reopen reproduces. S6-S7 block query (:135-148).
- S8 invalidate clears all (:82-85); S9-S10 authorityChanged rebinds
  installed, no-ops uninstalled (:96-101).
- S11-S12 a dead-epoch payload stays refused under its own epoch and
  under the rebound one (:26-30, Adapter :103-105).
Every check is derived from the source, not a run; all NOT_RUN.
