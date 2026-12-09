# 1ns-173 return - EyeRectResolver test port

No existing gorav test target is a home: the module's caller is in the gor tree (nearest candidate open-url-tests, Package.swift:200 of the d323efd5 tree). No port produced, per the card's stop rule.

Module: EyeRectResolver (in2-27). It is eye-rect resolver for the gor wireframe look's [wire] eye lines; README names WireGeometry.rects wiring and the vr180-look.

Evidence:
- Zero occurrences of EyeRectResolver anywhere under Sources/ or Tests/ of snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (grep over all 9 module names of this packet: 0 hits).
- The d323efd5 tree's 101-target Package.swift carries no wireframe, hand, face, eye or stamp target; the only 'face'/'stamp' path hits are unrelated (HDRSurfaceState.swift, SurfaceContract.swift, ObservationSurface.swift, mkv fixtures).
- The module's caller is named by the return's own README as app-side wiring (WireGeometry / the wireframe look / vr180-look). No wireframe, hand, face or eye source exists in the public gor archive (snapshots/LATEST/archive/gor, snapshots/4f8ae6aa.../archive/gor), so the caller sits in the private gor tree, same finding as 1ns-169, which the desk accepted (in2-143 asks for the call site).
- Nearest candidate in the d323efd5 tree: open-url-tests (Package.swift:200); still not a home, its host harness binds to playback/core modules, not to this module.

NOT_RUN: swift test of any target (no port produced, per the stop rule; also no Swift toolchain on this machine). Held files untouched.
