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
public struct VRLookState: Equatable {
    public var zoomCompensationBaselineHeightFrac: Double = 0.0075
    public var physicalGapFrac: Double = 0.0125
    public var eyeGapBlurFrac: Double = 0.5
    public var peripheralVignetteReferenceFovDeg: Double = 90.0
    public var parallaxCorrectionStrength: Double = 0.4
    public var parallaxCorrectionDisparity: Double = -0.4   // strength * -1
    public var peripheralVignetteStartFrac: Double = 0.25
    public var peripheralVignetteDarkenStrength: Double = 1.0
    public var peripheralVignetteBlurStrength: Double = 0.006 / 4
    public var peripheralVignetteMode: Int = 1
    public var zoomCompensationEnabled: Bool = true
    public var zoomCompensationStrength: Double = 0.0075
    public var zoomReferenceFovDeg: Double = 90.0
    public var parallaxCorrectionEnabled: Bool = true
    public var peripheralVignetteBlurSamples: Int = 9
    public var sphereRadiusMeters: Double = 1.7
    public var pureLookEnabled: Bool = false
    public init() {}
    // Lua lines 1411-1416: the pure-look experiment zeroes these four.
    public var effectivePhysicalGapFrac: Double { pureLookEnabled ? 0 : physicalGapFrac }
    public var effectiveEyeGapBlurFrac: Double { pureLookEnabled ? 0 : eyeGapBlurFrac }
    public var effectiveVignetteDarken: Double { pureLookEnabled ? 0 : peripheralVignetteDarkenStrength }
    public var effectiveVignetteBlur: Double { pureLookEnabled ? 0 : peripheralVignetteBlurStrength }
}

public enum VRLookShaderTwin {
    private typealias T = VRLookTemplate

    // MARK: transform helpers (mirror the Lua's semantics exactly)

    /// vr_replace_once: exactly one occurrence required (Lua error() else).
    private static func replaceOnce(_ source: String, _ before: String, _ after: String) -> String {
        var ranges: [Range<String.Index>] = []
        var start = source.startIndex
        while let r = source.range(of: before, range: start..<source.endIndex) {
            ranges.append(r)
            start = r.upperBound
        }
        precondition(ranges.count == 1, "vr180-look: source template mismatch")
        return source.replacingCharacters(in: ranges[0], with: after)
    }

    /// vr_remove_span: cut from the first marker up to (not including) the
    /// last marker, searched after the first marker ends.
    private static func removeSpan(_ source: String, _ firstMarker: String, _ lastMarker: String) -> String {
        guard let f = source.range(of: firstMarker),
              let l = source.range(of: lastMarker, range: f.upperBound..<source.endIndex) else {
            preconditionFailure("vr180-look: source span mismatch")
        }
        return String(source[..<f.lowerBound]) + source[l.lowerBound...]
    }

    /// gsub with n=1 (first occurrence only).
    private static func replaceFirst(_ source: String, _ before: String, _ after: String) -> String {
        guard let r = source.range(of: before) else { return source }
        return source.replacingCharacters(in: r, with: after)
    }

    /// The one real Lua pattern in the chain:
    /// "    vec2 actual_size=target_size;\n    vec2 out_size = [^\n]+\n    vec2 surface_pos=[^\n]+\n"
    /// -> "    vec2 out_size = target_size;\n" (global).
    private static func stripActualSizePattern(_ s: String) -> String {
        let head = "    vec2 actual_size=target_size;\n    vec2 out_size = "
        let tail = "    vec2 surface_pos="
        var out = ""
        var idx = s.startIndex
        while let a = s.range(of: head, range: idx..<s.endIndex) {
            guard let nl1 = s[a.upperBound...].firstIndex(of: "\n") else { break }
            let after1 = s.index(after: nl1)
            guard s[after1...].hasPrefix(tail), let nl2rel = s[after1...].firstIndex(of: "\n") else {
                // Not a full match here: emit one char and keep scanning (gsub behavior).
                out += s[idx...s.index(after: idx)]
                idx = s.index(after: idx)
                continue
            }
            out += s[idx..<a.lowerBound] + "    vec2 out_size = target_size;\n"
            idx = s.index(after: nl2rel)
        }
        out += s[idx...]
        return out
    }

    private static func f6(_ v: Double) -> String { String(format: "%.6f", v) }

    // MARK: template assembly (the VR180_LOOK_SOURCE expression)

    /// The raw template with the state's values baked in.
    public static func source(state: VRLookState = VRLookState()) -> String {
        var parts: [String] = []
        parts.append(T.seg0);  parts.append(f6(state.zoomCompensationBaselineHeightFrac))
        parts.append(T.seg1);  parts.append(f6(state.effectivePhysicalGapFrac))
        parts.append(T.seg2);  parts.append(f6(state.effectiveEyeGapBlurFrac))
        parts.append(T.seg3);  parts.append(f6(state.peripheralVignetteReferenceFovDeg))
        parts.append(T.seg4);  parts.append(f6(state.parallaxCorrectionStrength))
        parts.append(T.seg5);  parts.append(f6(state.parallaxCorrectionDisparity))
        parts.append(T.seg6);  parts.append(f6(state.peripheralVignetteStartFrac))
        parts.append(T.seg7);  parts.append(f6(state.effectiveVignetteDarken))
        parts.append(T.seg8);  parts.append(f6(state.effectiveVignetteBlur))
        parts.append(T.seg9);  parts.append(String(state.peripheralVignetteMode))
        parts.append(T.seg10); parts.append(state.zoomCompensationEnabled ? "1" : "0")
        parts.append(T.seg11); parts.append(f6(state.zoomCompensationStrength))
        parts.append(T.seg12); parts.append(f6(state.zoomReferenceFovDeg))
        parts.append(T.seg13); parts.append(state.parallaxCorrectionEnabled ? "1" : "0")
        parts.append(T.seg14); parts.append(String(state.peripheralVignetteBlurSamples))
        parts.append(T.seg15); parts.append(f6(state.sphereRadiusMeters))
        parts.append(T.seg16)
        return parts.joined()
    }

    /// The pass applied to every variant at the end (Lua lines 2613-2620).
    private static func commonPass(_ s: String) -> String {
        s.replacingOccurrences(of: "vec2(src_u, v)", with: "native_source_uv(src_u,v)")
         .replacingOccurrences(of: "vec2(src_u,v)", with: "native_source_uv(src_u,v)")
    }

    /// D3_TITLE_STATS + template with the first BIND line extended
    /// (Lua line 2390) - the state the pack variant is built from.
    private static func extendedPrePass(state: VRLookState) -> String {
        T.d3_title + replaceFirst(source(state: state),
                                  "//!BIND HOOKED\n", "//!BIND HOOKED\n//!BIND D3_TITLE\n")
    }

    // MARK: the three in-use states

    public static func extended(state: VRLookState = VRLookState()) -> String {
        commonPass(extendedPrePass(state: state))
    }

    /// vr_default_source (Lua lines 2407-2431), verbatim order.
    private static func defaultSource(_ s0: String, state: VRLookState) -> String {
        var s = removeSpan(s0, "//!PARAM vr_surface_w\n", "//!PARAM vr_source_layout\n")
        s = stripActualSizePattern(s)
        s = s.replacingOccurrences(of: "surface_pos", with: "HOOKED_pos")
        s = s.replacingOccurrences(of: "actual_size.y / actual_size.x", with: "out_size.y / out_size.x")
        s = s.replacingOccurrences(of: "    eye_uv=surface_uv(eye_uv,actual_size);\n", with: "")
        s = removeSpan(s, "    if(vr_plain>0.5) {\n", "    if (vr_flat_sbs > 0.5) {\n")
        s = removeSpan(s, "//!PARAM vr_source_x\n", "//!PARAM vr_aspect_override\n")
        s = replaceFirst(s, "vec2 blink_clamp",
                         "#define vr_source_x 0.0\n#define vr_source_y 0.0\n#define vr_source_w 1.0\n#define vr_source_h 1.0\nvec2 blink_clamp")
        s = replaceOnce(s, "    eye_aspect *= vr_crop_y / vr_crop_x;\n", "")
        s = replaceOnce(s, "    ndc_x *= vr_crop_x; ndc_y *= vr_crop_y; // menu viewport crop, never packed-eye seam\n\n", "")
        s = removeSpan(s, "//!PARAM vr_flat_sbs\n", "//!PARAM vr_yaw\n")
        s = removeSpan(s, "//!PARAM vr_zoomcomp_baseline\n", "//!HOOK MAIN\n")
        s = removeSpan(s, "    if (vr_flat_sbs > 0.5) {\n", "    // ── Roll-compensated eye partition")
        s = replaceOnce(s, "#define PHYSICAL_GAP_FRAC vr_gap_frac\n\n", "#define PHYSICAL_GAP_FRAC " + f6(state.effectivePhysicalGapFrac) + "\n")
        s = replaceOnce(s, "#define EYE_GAP_BLUR_FRAC vr_gap_blur_frac\n\n", "#define EYE_GAP_BLUR_FRAC " + f6(state.effectiveEyeGapBlurFrac) + "\n")
        s = replaceOnce(s, "#define PERIPHERAL_VIGNETTE_REFERENCE_FOV_DEG vr_vignette_ref_fov\n\n", "#define PERIPHERAL_VIGNETTE_REFERENCE_FOV_DEG " + f6(state.peripheralVignetteReferenceFovDeg) + "\n")
        s = replaceOnce(s, "#define ZOOM_COMPENSATION_BASELINE_HEIGHT_FRAC vr_zoomcomp_baseline\n\n", "#define ZOOM_COMPENSATION_BASELINE_HEIGHT_FRAC " + f6(state.zoomCompensationBaselineHeightFrac) + "\n")
        s = replaceOnce(s, "#define PARALLAX_CORRECTION_STRENGTH vr_parallax_strength\n\n", "#define PARALLAX_CORRECTION_STRENGTH " + f6(state.parallaxCorrectionStrength) + "\n")
        s = replaceOnce(s, "#define PARALLAX_CORRECTION_DISPARITY vr_parallax_disparity\n\n", "#define PARALLAX_CORRECTION_DISPARITY " + f6(state.parallaxCorrectionDisparity) + "\n")
        s = replaceOnce(s, "#define PERIPHERAL_VIGNETTE_START_FRAC vr_vignette_start\n\n", "#define PERIPHERAL_VIGNETTE_START_FRAC " + f6(state.peripheralVignetteStartFrac) + "\n")
        s = replaceOnce(s, "#define PERIPHERAL_VIGNETTE_DARKEN_STRENGTH vr_vignette_darken\n\n", "#define PERIPHERAL_VIGNETTE_DARKEN_STRENGTH " + f6(state.effectiveVignetteDarken) + "\n")
        s = replaceOnce(s, "#define PERIPHERAL_VIGNETTE_BLUR_STRENGTH vr_vignette_blur\n\n", "#define PERIPHERAL_VIGNETTE_BLUR_STRENGTH " + f6(state.effectiveVignetteBlur) + "\n")
        s = replaceOnce(s, "    // vr_fov is the horizontal fov; the vertical fov follows the eye's own aspect (unchanged from before the\n    // full-fill change, so filling the drawable does not rescale the image).\n", "")
        s = replaceOnce(s, "    vec2 out_size = target_size;\n    // ── Roll-compensated", "    vec2 out_size = target_size;\n\n    // ── Roll-compensated")
        s = replaceOnce(s, "vr_aspect_override > 0.0 ? vr_aspect_override : (out_size.x * 0.5) / out_size.y", "(out_size.x * 0.5) / out_size.y")
        return s
    }

    public static func legacy(state: VRLookState = VRLookState()) -> String {
        var s = defaultSource(source(state: state), state: state)
        // Lua lines 2596-2598: drop the blink PARAM span.
        guard let pa = s.range(of: "//!PARAM blink_top_bottom"),
              let pb = s.range(of: "//!PARAM vr_base_ipd", range: pa.lowerBound..<s.endIndex) else {
            preconditionFailure("vr180-look: legacy blink span mismatch")
        }
        s = String(s[..<pa.lowerBound]) + s[pb.lowerBound...]
        // Lua lines 2599-2603: stereo layout helpers from the RAW template.
        let raw = source(state: state)
        guard let ls = raw.range(of: "vec2 stereo_pair_uv"),
              let le = raw.range(of: "float screen_coverage", range: ls.upperBound..<raw.endIndex) else {
            preconditionFailure("vr180-look: layout helper span mismatch")
        }
        var helpers = String(raw[ls.lowerBound..<le.lowerBound])
        helpers = replaceOnce(helpers,
            "vr_surface_w>0.0 && vr_surface_h>0.0 ? vr_surface_w/vr_surface_h:target_size.x/target_size.y",
            "target_size.x/target_size.y")
        // Lua lines 2604-2606: drop Block185a up to the hook.
        s = removeSpan(s, "// Block185a: per-eye curved lid", "vec4 hook() {")
        // Lua line 2608: zero frame PARAMs and re-add the helpers.
        s = replaceOnce(s, "vec4 hook() {",
                        "#define vr_frame_fit 0.0\n#define vr_frame_spacing 0.0\n" + helpers + "vec4 hook() {")
        // Lua lines 2609-2612: the blink-order rewrite.
        s = replaceOnce(s, T.blink_before, T.blink_after)
        return commonPass(s)
    }

    public static func pack(state: VRLookState = VRLookState()) -> String {
        // Lua lines 2437-2592 (built from the extended source pre common pass).
        var s = extendedPrePass(state: state)
        s = replaceOnce(s, "//!PARAM vr_flat_mono\n", T.pack_params)
        s = replaceOnce(s, "vec4 hook() {\n    // MAIN hook with WIDTH/HEIGHT OUTPUT.w/h", T.pack1)
        s = replaceOnce(s, "    if (vr_flat_sbs > 0.5) {\n", T.pack2)
        return commonPass(s)
    }

    /// d3_budget.source (Lua lines 2633-2648): default-off experiment; when
    /// off, or not flat-mono mono-layout, the source passes unchanged.
    public static func d3BudgetSource(_ source: String, on: Bool, flatMono: Bool, sourceLayout: Int,
                                      conv: Double = 0, comp: Double = 0.35,
                                      far: Double = 0.015, near: Double = 0.010) -> String {
        guard on, flatMono, sourceLayout == 0 else { return source }
        let helper = String(format: T.d3_helper, conv, comp, far * 0.5, near * 0.5)
        var s = replaceFirst(source, "float d3_depth", helper + "float d3_depth")
        s = s.replacingOccurrences(of: "float disp=vr_d3_gain*(d3_depth(uv,0.5)-0.5);",
                                   with: "float disp=vr_d3_gain*(d3_depth(uv,0.5)-0.5);\n            disp=d3_budget_map(disp);")
        s = s.replacingOccurrences(of: "float disp = vr_d3_gain * (d3_depth(uv,vr_pk_conv) - vr_pk_conv);",
                                   with: "float disp = vr_d3_gain * (d3_depth(uv,vr_pk_conv) - vr_pk_conv);\n    disp=d3_budget_map(disp);")
        return s
    }
}
