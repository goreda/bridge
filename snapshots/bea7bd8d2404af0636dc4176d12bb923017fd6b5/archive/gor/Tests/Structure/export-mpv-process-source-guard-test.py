#!/usr/bin/env python3
"""Source-shape guard for Export/MpvSource.swift (199el item 1, route P1). NOT a behaviour test: Swift/Darwin is not compiled on this box (NOT_RUN).
Pins the safety properties: second process under MPVLifeline, own dir/socket, at most two PNG files each deleted and size-capped, no colour conversion (no CGContext,
no draw), fail-closed layout checks, plan pts cross-check, and the shaders-apply probe. Mutants must go RED.

The frame is a WINDOW-mode screenshot of exactly the job raster (MpvSource.swift:395-397: keepaspect=no, the window-mode target pinned to the video-mode target, so mpv's scaler
runs before photon-grain's output hook and the grain is made at the export size). The rule pinned here is that raster and its reason, not the spelling of one call: the anchor
and its mutant both name the window send, so a later refactor that keeps the window raster stays green while a return to video mode goes red."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
S = (R / 'Sources/gor/Export/MpvSource.swift').read_text()
NEED = [
 'try MPVLifeline.run(q)', 'MPVLifeline.close(for: p)', 'attributes: [.posixPermissions: 0o700]', 'guard sock.utf8.count < 100 else',
 '"--ao=null"', '"--no-osc"', '"--macos-app-activation-policy=prohibited"', '"--screenshot-directory=\\(d)"', '"--cache=no"',
 'let file = d + "/f\\(n % 2).png"', 'defer { try? FileManager.default.removeItem(atPath: file) }',
 'guard size <= cap else', 'let cap = Int64(w) * Int64(h) * 8 + 65_536', '["screenshot-to-file", file, "window"]',
 'guard let cs = img.colorSpace, cs.model == .rgb else', 'guard bpc == 8 || bpc == 16 else', '"--log-file=\\(d)/render-mpv.log"', 'guard tries < 5, !isCancelled else', 'mpv said: \\(why)', 'playback-time moved to',
 'little = order == .byteOrder16Little || order == .byteOrder32Little', 'o[q + c * 2] = little ? s[0] : s[1]', 'bpc=\\(bpc) bpp=\\(bpp) alpha=', 'guard !opaqueFailure else', 'img.dataProvider?.data',
 'guard diff > 0 else { throw ExportMpvRenderError.frame("the look\'s shaders did not change the screenshot frame: the look would not be baked") }',
 'abs(t - planned) > max(0.001,', 'try probeShadersApply(look: look)', 'guard !wanted.isEmpty else',
 'if i >= cfg.ptsTicks.count { try checkShadersUnchanged(); return nil }', 'if again.layout == previous.layout, again.data == previous.data { break }', 'guard attempts <= 3 else', 'cfg.durationTicks.count == cfg.ptsTicks.count', '"--load-scripts=no"', '"--no-ontop"', 'try applyLook(look)', 'command(["set_property", name, list])', 'command(["set_property", name, map])', 'command(["get_property", property])', 'static func canonicalString(', 'for (path, digest) in shaderDigests where Self.fileDigest(path) != digest', 'd.count <= 4 << 20', 'if !p.isRunning && !FileManager.default.fileExists(atPath: sock) {', 'kill(p.processIdentifier, SIGKILL)',
]
def check(t):
    e = [n for n in NEED if n not in t]
    if 'CGContext' in t or '.draw(' in t or 'CGColorSpaceCreate' in t: e.append('colour conversion path present')
    return e
errs = check(S)
muts = {'scripts loaded': ('"--load-scripts=no"', '"--load-scripts=yes"'), 'look not applied': ('try applyLook(look)', ''), 'shader drift ignored': ('where Self.fileDigest(path) != digest', 'where false'),
 'string readback': ('command(["get_property", property])', 'command(["get_property_string", property])'), 'shaders as string': ('command(["set_property", name, list])', 'command(["set_property_string", name, value])'),
 'no lifeline': ('try MPVLifeline.run(q)', 'try q.run()'), 'no size cap': ('guard size <= cap else', 'guard true else'), 'three files': ('n % 2', 'n % 3'),
 'file kept': ('defer { try? FileManager.default.removeItem(atPath: file) }', ''), 'probe passes identical': ('guard diff > 0 else', 'guard diff >= 0 else'),
 'probe not called': ('try probeShadersApply(look: look)', ''), 'alpha ignored': ('guard !opaqueFailure else', 'guard true else'), 'any depth': ('guard bpc == 8 || bpc == 16 else', 'guard true else'),
 'video mode instead of the window raster': ('"screenshot-to-file", file, "window"', '"screenshot-to-file", file, "video"'), 'time unchecked': ('abs(t - planned) > max(0.001,', 'abs(t - planned) > 1e9 + max(0.001,'),
 'audio on': ('"--ao=null"', '"--ao=coreaudio"'), 'no settle': ('if again.layout == previous.layout, again.data == previous.data { break }', 'break'), 'unbounded settle': ('guard attempts <= 3 else', 'guard attempts <= 3000000 else'), 'shared dir': ('attributes: [.posixPermissions: 0o700]', 'attributes: nil')}
for n, (a, b) in muts.items():
    assert a in S, 'anchor ' + n
    if not check(S.replace(a, b)): errs.append('mutant not caught: ' + n)
conv = S + '\nlet c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: 0)'
if not check(conv): errs.append('mutant not caught: colour conversion added')
if errs: print('FAIL', errs); sys.exit(1)
print('ok: process source pinned, %d mutants caught' % (len(muts) + 1))
