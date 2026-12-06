import Foundation

// P23 photon-sharp family (arch-198m standing order, item c): Swift shader
// generator whose output is byte-equal to the GLSL the live pinned Lua
// generator writes. Family claimed by in2tinct (lab-b). photon-grain stays
// under its license/provenance hold; vr180-look belongs to lane a.
//
// Source pin: goreda/instinct 56181f7699d792a3a3e095caf2e807a551be46f9
// archive/gor/Resources/vendor/mpv/scripts/photon-sharp.lua sha256
// f9aeedb4265d281ec87d9bdea6b45168d9af6431ce353a554202d44b2f7c46d1
// (bridge copy: goreda/bridge @ 6220b0e8, packets/W-gdb-ops-p23-001-inputs/lua/photon-sharp.lua).
// Capture/implementation boundary (Ops packet W-gdb-ops-p23-001): MAINPRESUB
// hook; baked define photon_sharp_bake() at Lua lines 879-883.
//
// The embedded texts below are not transcriptions: they are byte-extracted
// from the LIVE Lua's own load-time output, produced by running the pinned
// script under Lua (lupa 2.8, Linux) with an mp stub plus a minimal
// photon-common preload stub (12 load-time entry points; photon-common.lua
// is private product code and not vendored) and one appended capture-only
// `return` of the two chunk-scope source locals. The live script's own
// written files were captured and cross-checked against the reconstruction
// bake(template) and bake(template)+phase2 - all byte-equal (see
// capture-transcript.txt). Linux-run live truth, not a Darwin/GPU verdict.
//
// Byte-lock fixtures (live capture, this workspace):
//   photon-sharp.glsl (main route, post-bake)
//     sha256 bd88d888d9fb8cfd84c909e27438e00a8796ab965362c94975382eeda0f90761
//   photon-sharp-temporal.glsl (bake(template)+phase2)
//     sha256 e12441759cce0e7e271f663ac3aa2999a25ef6bc307016c01fade9a3643083bc
//   photon-sharp-template.glsl (PHOTON_SHARP_SHADER_SOURCE, pre-bake)
//     sha256 04c3fef04d9c519e9a84300ef408198a6d367c03add7c1fdc28081ceff450baa
//   photon-sharp-phase2.glsl (PHOTON_SHARP_SHADER_SOURCE_PHASE2)
//     sha256 8b05321cafe84e0142b7df94702ec30c509f9a008c3e14110da96c28b536e29c
//
// INGEST STATE (gorav lane c, DR-0022): Linux swiftc (6.1.2, -O) compiles
// this file and emitGLSL both routes byte-equal to the two fixtures above
// (witness: photon-sharp-tests); the Darwin compile is owed to Ops'
// baseline batch. Ingest corrections vs the supplied H0608 file (Ops
// review, parent decision): default-only API (the arbitrary public
// amountClampMax parameter was dropped - it admitted nan/inf/overflow
// defines with no byte-lock coverage) and the glslParamNames doc claim
// corrected (it is NOT the Lua push_params payload order).
//
// RUNTIME-PORT CAVEAT: the pin's runtime push logic no longer matches
// current instinct main: d1f38023 replaced it with simpler open-loop rules
// (FACTOR base 1.50, multiplier 0.75/1.0). Any future port of the runtime
// push semantics must target current instinct main photon-sharp.lua
// (sha256 555a33184bb2409044253132e1ba2ca65d2a0af10ce5b05017b43d6875fc953c),
// NOT the old pin. The generator surface (template + phase2 + bake) is
// byte-identical across both script versions.

