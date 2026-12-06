// returns/in2-2 - in2-2 shader twin (lane in2-2, gorav P23, M3).
// A Swift generator that reproduces vr180-look.lua's GLSL byte for byte for
// every look state in use, then MSL from the same description.
// Foundation only, no new imports. Source of truth: vr180-look.lua @
// 488cd02d0121c65bed40bdf722c840c6c8ddef13 (vr180-look.glsl texts built by
// the Lua: extended / legacy / pack, plus the default-off d3_budget runtime
// rewrite). The template text and edit blocks live in VRLookTemplate.swift
// (generated mechanically; see gen_swift.py).

import Foundation

/// The look state: every value the Lua bakes into the shader text.
/// Defaults reproduce the shipped bytes (VR_PURE_LOOK_ENABLED is a
/// compile-time false in the Lua at this commit).
