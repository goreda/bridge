#!/usr/bin/env python3
"""Test for tools/export_frame_diff_probe.py (199em item 2 debug tool): a fake mpv IPC server proves snap's protocol, pause refusal and the read-only rule (no seek/pause/set_property sent to
the playing mpv); synthetic PNGs prove diff EQUAL/DIFFERENT; recipe_args is pinned against the real client-list. Mutants must go RED. mpv itself NOT_RUN (no mpv here)."""
import importlib.util, json, os, pathlib, socket, struct, sys, tempfile, threading, zlib
R = pathlib.Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('fd', R / 'tools/export_frame_diff_probe.py'); fd = importlib.util.module_from_spec(spec); spec.loader.exec_module(fd)
SRC = (R / 'tools/export_frame_diff_probe.py').read_text(); errs = []
def png(path, w, h, px):
    raw = b''.join(b'\0' + bytes(px(x, y, c) for x in range(w) for c in range(3)) for y in range(h))
    chunk = lambda t, b: struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b) & 0xffffffff)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
d = tempfile.mkdtemp(); a, b, c = d + '/a.png', d + '/b.png', d + '/c.png'
png(a, 4, 3, lambda x, y, k: x * 10 + y + k); png(b, 4, 3, lambda x, y, k: x * 10 + y + k); png(c, 4, 3, lambda x, y, k: x * 10 + y + k + (5 if (x, y, k) == (2, 1, 1) else 0))
if fd.png_diff(a, b) != (None, (36, 0, 0)): errs.append('equal pngs %s' % (fd.png_diff(a, b),))
if fd.png_diff(a, c) != (None, (36, 1, 5)): errs.append('different pngs %s' % (fd.png_diff(a, c),))
# fake playing mpv
sock_path = d + '/p.sock'; seen = []; state = {'pause': True}
props = {'pause': True, 'time-pos': 12.5, 'path': '/x/y.mov', 'vf': [], 'cscale': 'ewa_lanczossharp', 'options/load-scripts': True, 'options/scripts': [], 'options/script-opts': {'photon-scriptdir': '/c/scripts', 'gor_fit-crop-session': 'S'},
         'osd-dimensions': {'w': 1036, 'h': 582}}
for k in fd.F1: props[k] = ''
def serve():
    srv = socket.socket(socket.AF_UNIX); srv.bind(sock_path); srv.listen(8)
    while True:
        try: cn, _ = srv.accept()
        except Exception: return
        line = cn.makefile().readline(); o = json.loads(line); seen.append(o['command'])
        cmd = o['command']; data = None
        if cmd[0] == 'get_property': data = props[cmd[1]] if cmd[1] in props else None
        if cmd[0] == 'screenshot-to-file': png(cmd[1], 4, 3, lambda x, y, k: 0)
        cn.sendall((json.dumps({'error': 'success', 'data': data, 'request_id': o['request_id']}) + '\n').encode()); cn.close()
threading.Thread(target=serve, daemon=True).start()
import time; time.sleep(0.2)
class A: pass
x = A(); x.ipc = sock_path; x.out = d + '/o'; x.n = 1
if fd.cmd_snap(x) != 0 or not os.path.exists(d + '/o/play-1.png') or json.load(open(d + '/o/snap-1.json'))['time-pos'] != 12.5: errs.append('snap did not write')
bad = [c for c in seen if c[0] in ('seek', 'set_property', 'set_property_string', 'cycle', 'loadfile', 'quit', 'frame-step')]
if bad or props['pause'] is not True: errs.append('playing mpv was written to: %s' % bad)
props['pause'] = False; x.n = 2
if fd.cmd_snap(x) != 2: errs.append('snap must refuse an unpaused player')
snap = json.load(open(d + '/o/snap-1.json'))
snap['load-scripts'] = True; snap['scripts'] = []; snap['script-opts'] = {'photon-scriptdir': '/c', 'gor_fit-crop-session': 'S', 'osc-visibility': 'never'}
cd = tempfile.mkdtemp(); os.makedirs(cd + '/scripts')
for f in ['photon.lua', 'photon-grain.lua', 'photon-common.lua', 'gor-fit.lua', 'vr180-look.lua']: open(cd + '/scripts/' + f, 'w').write('')
args, paths, notl = fd.recipe_args(snap, cd, '/s', '/d')
if [os.path.basename(p) for p in paths] != ['photon-common.lua', 'photon-grain.lua', 'photon.lua', 'vr180-look.lua'] or notl != ['gor_fit']: errs.append('recipe scripts %s %s' % (paths, notl))
if '--script-opts-add=photon-scriptdir=/c' not in args or any('gor_fit' in q for q in args if q.startswith('--script-opts')) or '--load-scripts=no' not in args: errs.append('recipe opts')
# mutants: source pins
for m, n in [('if g("pause") is not True', 'if False'), ('["screenshot-to-file", png, "video"]', '["screenshot-to-file", png, "window"]'), ('"--load-scripts=no"', '"--load-scripts=yes"'), ('def photon_family(name): return name.startswith("photon") or name == "vr180_look"', 'def photon_family(name): return True')]:
    if m not in SRC: errs.append('missing pin ' + m[:30])
if 'seek' in SRC.split('def cmd_snap')[1].split('def cmd_render')[0] or 'set_property' in SRC.split('def cmd_snap')[1].split('def cmd_render')[0]: errs.append('snap section writes to the playing mpv')
if errs: print('FAIL', errs); sys.exit(1)
print('ok: frame diff probe tool (fake-ipc snap read-only + pause refusal, png diff, recipe args); mpv NOT_RUN')
