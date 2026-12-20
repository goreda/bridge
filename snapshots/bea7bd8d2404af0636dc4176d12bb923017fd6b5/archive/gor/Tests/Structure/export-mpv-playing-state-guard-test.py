#!/usr/bin/env python3
"""Guard for 199eo (supersedes the 199em item 2 script route, withdrawn): the render instance runs NO script (--load-scripts=no, no --script=, no script-opts, no settleScripts, no mpv.out), the look is the
snapshot applied over IPC, vf and cscale are pinned, the grain clock sets GR_ANIM_BUCKET per frame and the comparisons drop that one key, the plan ends without frame-step, the settle double-shot is
frame 0 and every 50th, one cost row per 100 frames, the size refusal and the refusal text come from the feed builder, the playing-state read keeps its queries. Source-level pins (Swift derlenmedi) with
mutants plus a Python model of comparable/grainBucket. NOT a behaviour test of mpv."""
import pathlib, sys, json, math
R = pathlib.Path(__file__).resolve().parents[2]; E = R / 'Sources/gor/Export'
S = (E / 'MpvSource.swift').read_text(); P = (E / 'MpvSource.swift').read_text(); U = (E / 'UI.swift').read_text()
J = (E / 'Job.swift').read_text()
L = (E / 'MpvSource.swift').read_text(); C = (E / 'Receipts.swift').read_text()
NEED_S = ['query("vf")', 'query("cscale")', 'query("osd-dimensions")', 'throw ReadError.missing(missing)', 'missing.append("vf")', 'let cs = (query("cscale") as? String) ?? ""']
NEED_P = ['try setScalar(name, value)', '["set_property", name, ExportMpvLook.nativeValue(text)]', '"set_property", "glsl-shaders", [Any]()', '"--load-scripts=no"', 'try applyLook(look)\n        try pinPlayingState()', 'try setBucket(pts: pts)', 'if n % 50 == 0 {', 'if i >= cfg.ptsTicks.count { try checkShadersUnchanged(); return nil }',
          'optsMap[key] = ExportMpvLook.bucketText(', '["set_property", "vf"', 'costStep += ms(tStep)', 'public func takeCost()', 'try checkPlayingState()\n        for (path']
NEED_L = ['public static func nativeValue(_ text: String) -> Any', 'log("render error: \\(error)")', 'comparable(name, got) == comparable(name, wanted)', 'hasSuffix("GR_ANIM_BUCKET")', 'public static func grainRate(fps: Double)', 'if delivered % 100 == 0, let c = source.takeCost()', 'render cost frames=']
NEED_U = ['capture.look.scripts["photon-grain"]', 'grainScript["anim_offset"]', 'ExportMpvLook.grainRate(fps: Double(plan.entries.count - 1) / span)', 'func refuse(_ why: String) -> ExportRGBA64FrameFeed?', 'renderReason.set(why)', 'renderRefusalText: { renderReason.get() }', 'guard job.raster.w == job.source.width, job.raster.h == job.source.height else', 'grainRate: grainRate, grainOffset: grainOffset', 'playingState(for: job.source.path)']
NEED_C = ['renderRefusalText?() ?? "the render feed could not be built"', 'renderRefusalText: i.renderRefusalText']
ABSENT_S = ['loadScripts', 'extraScripts', 'scriptOpts', 'struct Plan', 'clientName', 'options/script-opts']
ABSENT_P = ['set_property_string", name, value', 'set_property", "glsl-shaders", ""', '--script=', 'script-opts-add', 'settleScripts', 'mpv.out', 'scripts loaded=', 'clientNames', 'eof-reached', 'sf % 100']
errs = []
for a in ['unpinnedControls: Set<String> = ["anim_rate", "anim_offset"]', 'map(pinnedControls(scripts[n]!))', 'public func firstDifference(from other: PhotonLookSnapshot)', 'first difference: ']:
    if a not in J: errs.append('fence pin: ' + a[:40])
if 'map(pinnedControls(scripts[n]!))' in J and 'map(scripts[n]!)' in J: errs.append('pin still over the clock')
if 'while pipeline.closePending, Date() < until' not in J: errs.append('no bounded wait for the close after a run error')
if "the run's own error: " not in J: errs.append('backendHung hides the run error')
def chk(n, t): return [x for x in n if x not in t]
for name, need, t in [('S', NEED_S, S), ('P', NEED_P, P), ('L', NEED_L, L), ('U', NEED_U, U), ('C', NEED_C, C)]: errs += [name + ' missing ' + x[:50] for x in chk(need, t)]
errs += ['still present: ' + a for a in ABSENT_P if a in P] + ['playing state still has ' + a for a in ABSENT_S if a in S]
errs += ['render instance writes an owner log: ' + a for a in ('gor_diag.log', 'photon-grain-size.log', 'write-filename-in-watch-later') if a in P]
errs += ['render log must stay in the render temp dir (render-mpv.log)' for _ in [0] if P.count('--log-file=') != P.count('--log-file=\\(d)/render-mpv.log')]
muts = [(P, 'try setScalar(name, value)', '_ = try command(["set_property_string", name, value])', NEED_P), (L, 'public static func nativeValue(_ text: String) -> Any', 'public static func nativeValueX(_ text: String) -> Any', NEED_L), (P, '"--load-scripts=no"', '"--load-scripts=yes"', NEED_P), (P, 'try setBucket(pts: pts)', '', NEED_P), (P, 'if n % 50 == 0 {', 'if true {', NEED_P), (P, 'if i >= cfg.ptsTicks.count { try checkShadersUnchanged(); return nil }', '', NEED_P),
        (L, 'comparable(name, got) == comparable(name, wanted)', 'got == wanted', NEED_L), (L, 'hasSuffix("GR_ANIM_BUCKET")', 'hasSuffix("X")', NEED_L), (L, 'if delivered % 100 == 0, let c = source.takeCost()', 'if false, let c = source.takeCost()', NEED_L),
        (U, 'guard job.raster.w == job.source.width, job.raster.h == job.source.height else', 'guard true else', NEED_U), (U, 'renderRefusalText: { renderReason.get() }', '', NEED_U), (U, 'renderReason.set(why)', '', NEED_U), (U, 'ExportMpvLook.grainRate(fps: Double(plan.entries.count - 1) / span)', 'ExportMpvLook.grainRate(fps: 24)', NEED_U), (L, 'log("render error: \\(error)")', '', NEED_L),
        (C, 'renderRefusalText?() ?? "the render feed could not be built"', '"the render feed could not be built"', NEED_C), (S, 'missing.append("vf")', '', NEED_S)]
for t, a, b, need in muts:
    assert a in t, a
    if not chk(need, t.replace(a, b, 1)): errs.append('mutant not caught: ' + a[:40])
# model of nativeValue, mirrored by tools/export_mpv_set_property_check.py and run against real mpv 0.34.1 (flag "false"/"true" through set_property_string was refused, native bool accepted)
import importlib.util
spec = importlib.util.spec_from_file_location('spc', str(R / 'tools/export_mpv_set_property_check.py')); spc = importlib.util.module_from_spec(spec); spec.loader.exec_module(spc)
for t, want in [('false', False), ('true', True), ('0', 0), ('-3', -3), ('203', 203), ('auto', 'auto'), ('2.5', 2.5), ('1036x520+0+0', '1036x520+0+0'), ('bt.1886', 'bt.1886')]:
    if spc.native(t) != want or type(spc.native(t)) is not type(want): errs.append('nativeValue model %r' % t)
# model: comparable drops only the bucket key; grain clock
def comparable(v):
    m = json.loads(v); return json.dumps({k: x for k, x in m.items() if not k.endswith('GR_ANIM_BUCKET')}, sort_keys=True)
def bucket(sec, rate, off): return math.floor(max(sec, 0) * rate + (0.5 if rate >= 5 else 0)) + off
a = json.dumps({'photon-grain/GR_ANIM_BUCKET': '3.0', 'photon-grain/GR_AMOUNT': '1'}); b = json.dumps({'photon-grain/GR_AMOUNT': '1', 'photon-grain/GR_ANIM_BUCKET': '99.000000'}); c = json.dumps({'photon-grain/GR_AMOUNT': '2', 'photon-grain/GR_ANIM_BUCKET': '3.0'})
if comparable(a) != comparable(b) or comparable(a) == comparable(c): errs.append('model comparable')
bs = [bucket(i / 24, 24, 137) for i in range(50)]
if len(set(bs)) != 50: errs.append('model: adjacent frames must have distinct buckets'); 
if bucket(0, 24, 0) != 0 or bucket(1 / 60, 60, 0) != 1: errs.append('model bucket values')
if errs: print('FAIL', errs); sys.exit(1)
print('ok: 199eo render instance pinned (no scripts, grain clock, end of plan, settle cut, cost row, refusal text, size refusal), %d source mutants caught (Swift derlenmedi)' % len(muts))
