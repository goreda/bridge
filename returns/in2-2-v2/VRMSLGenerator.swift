// VRMSLGenerator.swift — MSL text emitter for vr180-look states (in2-2 part 2).
// Emits Metal Shading Language from the same VRLookState description that
// VRLookShaderTwin emits GLSL from. The translation is a DOCUMENTED MECHANICAL
// MAPPING (MAPPING section below); nothing is hand-typed shader logic.
// NOT_RUN: Metal compile check happens on the owner's build (goreda), not here.
import Foundation

enum VRMSLGenerator {
    // MAPPING (every rule is mechanical, applied to the generated GLSL text):
    //  1. mpv plumbing directives (//!HOOK //!BIND //!PARAM //!TYPE //!WIDTH
    //     //!HEIGHT //!DESC //!SAVE ...) are stripped; the //!PARAM names
    //     become the fields of `struct VRUniforms` (all are //!TYPE float).
    //  2. HOOKED_tex(uv)   -> vr.tex.sample(vr.smp, uv)
    //     D3_TITLE_tex(uv) -> vr.title.sample(vr.smp, uv)   (only when present)
    //     HOOKED_pos -> vr.pos   HOOKED_size -> vr.size   target_size -> vr.target
    //  3. vec2/vec3/vec4 -> float2/float3/float4; mat2 -> float2x2.
    //     GLSL and MSL matrix scalar constructors are both column-major, so
    //     mat2(a,b,c,d) -> float2x2(a,b,c,d) preserves element order.
    //  4. dFdx/dFdy -> dfdx/dfdy. clamp/mix/fract/smoothstep/step/length/dot/
    //     normalize/abs/sign/floor/pow/exp/exp2/sin/cos/tan/atan/min/max keep
    //     their names in the Metal stdlib. mod/fmod are NOT used by the source.
    //  5. Every PARAM identifier vr_x referenced in the body -> vr.u.vr_x.
    //     #define lines whose value is a PARAM name (the PARAM-backed tuning
    //     defines) become `#define NAME vr.u.vr_x`; literal #defines are kept
    //     verbatim (MSL runs the same C preprocessor).
    //  6. mpv's implicit hook plumbing is carried in `struct VR`, passed by
    //     reference to every shader function: definitions/prototypes gain a
    //     leading `thread VR& vr` parameter and call sites gain `vr, `. hook()
    //     becomes hook(thread VR& vr) and is called by the fragment entry.
    //  7. The fragment entry `vr_look_fragment` is the INTEGRATION SEAM: it
    //     wires uniforms, textures and a sampler into VR and calls hook. It is
    //     a template for the owner's pipeline, not a claim about their render
    //     graph (HOOKED_pos/size/target semantics are theirs to bind).
    static func emit(variant: String, glsl: String) -> String {
        // Split the mpv source into passes at //!HOOK boundaries (mpv compiles
        // each pass separately; the extended/pack sources carry a D3_TITLE
        // statistics pre-pass before the main pass).
        let allLines = glsl.components(separatedBy: "\n")
        var passes: [[String]] = [[]]
        for line in allLines {
            if line.hasPrefix("//!HOOK") && !passes[passes.count - 1].isEmpty { passes.append([]) }
            passes[passes.count - 1].append(line)
        }
        var params: [String] = []
        for line in allLines where line.hasPrefix("//!PARAM") {
            let p = line.components(separatedBy: " ")
            if p.count == 2 && !params.contains(p[1]) { params.append(p[1]) }
        }

        func rewritePass(_ raw: [String], hookName: String) -> (code: String, usesTitle: Bool) {
            let body = raw.filter { !$0.hasPrefix("//!") }
            let usesTitle = raw.joined(separator: "\n").contains("D3_TITLE_tex")
            var text = body.joined(separator: "\n")
            let fnPat = try! NSRegularExpression(
                pattern: #"^(?:vec[234]|float|void|int|bool|mat2)\s+([A-Za-z_]\w*)\s*\("#,
                options: [.anchorsMatchLines])
            var fnNames: [String] = []
            for m in fnPat.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                let n = String(text[Range(m.range(at: 1), in: text)!])
                if !fnNames.contains(n) { fnNames.append(n) }
            }
            func sub(_ pattern: String, _ template: String, _ options: NSRegularExpression.Options = []) {
                let re = try! NSRegularExpression(pattern: pattern, options: options)
                text = re.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text),
                                                   withTemplate: template)
            }
            // Rule 2: texture sampling and plumbing identifiers.
            sub(#"\bHOOKED_tex\s*\("#, "vr.tex.sample(vr.smp, ")
            sub(#"\bD3_TITLE_tex\s*\("#, "vr.title.sample(vr.smp, ")
            sub(#"\bHOOKED_pos\b"#, "vr.pos")
            sub(#"\bHOOKED_size\b"#, "vr.size")
            sub(#"\btarget_size\b"#, "vr.target")
            // Rule 5a: PARAM-backed defines.
            for p in params {
                sub(#"^#define (\w+) "# + NSRegularExpression.escapedPattern(for: p) + #"$"#,
                    "#define $1 vr.u." + p, [.anchorsMatchLines])
            }
            // Rule 6: one hook per pass (no internal call sites; proto + def only).
            sub(#"\bhook\s*\(\s*\)"#, hookName + "(thread VR& vr)")
            for f in fnNames where f != "hook" {
                let e = NSRegularExpression.escapedPattern(for: f)
                sub(#"(?<![\w.])"# + e + #"\s*\("#, f + "(vr, ")
                sub(#"^((?:vec[234]|float|void|int|bool|mat2)\s+)"# + e + #"\(vr, "#,
                    "$1" + f + "(thread VR& vr, ", [.anchorsMatchLines])
            }
            // Rule 3/4: type and derivative renames.
            sub(#"\bvec2\b"#, "float2"); sub(#"\bvec3\b"#, "float3"); sub(#"\bvec4\b"#, "float4")
            sub(#"\bmat2\b"#, "float2x2")
            sub(#"\bdFdx\b"#, "dfdx"); sub(#"\bdFdy\b"#, "dfdy")
            // Rule 5b: remaining bare PARAM references (not preceded by . or word char).
            for p in params {
                sub(#"(?<![.\w])"# + NSRegularExpression.escapedPattern(for: p) + #"\b"#, "vr.u." + p)
            }
            return (text, usesTitle)
        }

        // Pass names: a pass containing //!SAVE D3_TITLE is the statistics pre-pass.
        var rewritten: [(name: String, code: String, usesTitle: Bool)] = []
        for (i, raw) in passes.enumerated() {
            let isStats = raw.contains { $0.hasPrefix("//!SAVE") && $0.contains("D3_TITLE") }
            let name = passes.count == 1 ? "main" : (isStats ? "d3title_stats" : "main")
            let r = rewritePass(raw, hookName: "hook_" + name)
            rewritten.append((name, r.code, r.usesTitle))
            _ = i
        }
        let anyTitle = rewritten.contains { $0.usesTitle }

        var out = """
        // vr_look_\(variant).metal — MSL twin of vr180-look (\(variant)) generated by VRMSLGenerator.
        // NOT_RUN: compile check is the owner's build step (goreda). Mapping rules are documented
        // in VRMSLGenerator.swift (MAPPING comment).
        #include <metal_stdlib>
        using namespace metal;

        struct VRUniforms {
        \(params.map { "    float \($0);" }.joined(separator: "\n"))
        };

        struct VR {
            VRUniforms u;
            float2 pos;      // mpv HOOKED_pos
            float2 size;     // mpv HOOKED_size
            float2 target;   // mpv target_size
            texture2d<float> tex;    // mpv HOOKED
        \(anyTitle ? "    texture2d<float> title;  // mpv D3_TITLE\n" : "")    sampler smp;
        };

        """
        for p in rewritten {
            out += p.code + "\n"
        }
        out += """
        // NOT WIRED (v2): the fragment entries below are a template, not a pipeline contract. No issuer
        // contract exists for HOOKED_pos / HOOKED_size / target_size. Placeholders: pos = stage-in uv,
        // size = size of the hooked texture, target = size (a stand-in). Do not ship without the contract.
        // INTEGRATION SEAM (template; the owner binds the real pipeline state). One fragment
        // entry per mpv pass; the owner wires the passes in the same order mpv runs them.
        struct VRLookIn { float2 uv [[user(locn0)]]; };

        """
        for p in rewritten where p.code.contains("hook_" + p.name + "(thread VR& vr)") {
            let titleArg = p.usesTitle ? "\n                                 texture2d<float> d3title [[texture(1)]]," : ""
            let titleBind = p.usesTitle ? "\n    vr.title = d3title;" : ""
            out += """
            fragment float4 vr_look_\(p.name)_fragment(VRLookIn in [[stage_in]],
                                         constant VRUniforms& uni [[buffer(0)]],
                                         texture2d<float> hooked [[texture(0)]],\(titleArg)
                                         sampler s [[sampler(0)]]) {
                VR vr;
                vr.u = uni;
                vr.tex = hooked;\(titleBind)
                vr.smp = s;
                vr.pos = in.uv;
                vr.size = float2(float(hooked.get_width()), float(hooked.get_height()));
                vr.target = vr.size; // NOT WIRED: placeholder, integration supplies the real target size
                return hook_\(p.name)(vr);
            }

            """
        }
        return out
    }

}
