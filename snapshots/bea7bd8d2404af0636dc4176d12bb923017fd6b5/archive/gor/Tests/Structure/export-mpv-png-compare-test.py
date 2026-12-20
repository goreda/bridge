#!/usr/bin/env python3
"""Behaviour test (runs here, stdlib only) for tools/export_mpv_png_compare.py: synthetic PNGs written with every filter type (none/sub/up/avg/paeth), 8-bit RGB, 8-bit RGBA and
16-bit RGB, compared with matching raw frames must be EQUAL; one flipped sample must be DIFFERENT; size/depth mismatches are refused. Mutants of the tool must fail."""
import importlib.util, pathlib, random, struct, sys, zlib
R = pathlib.Path(__file__).resolve().parents[2]
SRC = (R / 'tools/export_mpv_png_compare.py').read_text()
def load(text, name='m'):
    spec = importlib.util.spec_from_loader(name, loader=None); mod = importlib.util.module_from_spec(spec); exec(compile(text, name, 'exec'), mod.__dict__); return mod
def make_png(w, h, depth, ctype, pix, rnd):
    ch = {2: 3, 6: 4}[ctype]; bpp = ch * depth // 8; stride = w * bpp; out = b''; prev = bytearray(stride)
    for y in range(h):
        line = bytearray(pix[y * stride:(y + 1) * stride]); f = y % 5; enc = bytearray(stride)
        for i in range(stride):
            a = line[i - bpp] if i >= bpp else 0; b = prev[i]; c = prev[i - bpp] if i >= bpp else 0
            pr = [0, a, b, (a + b) // 2, None][f]
            if f == 4:
                p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c); pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
            enc[i] = (line[i] - pr) & 255
        out += bytes([f]) + bytes(enc); prev = line
    def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    return b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, depth, ctype, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(out)) + chunk(b'IEND', b'')
def case(mod, depth, ctype, flip=False):
    rnd = random.Random(depth * 10 + ctype); w, h = 13, 11; ch = {2: 3, 6: 4}[ctype]; sb = depth // 8
    pix = bytes(rnd.randrange(256) for _ in range(w * h * ch * sb))
    png = make_png(w, h, depth, ctype, pix, rnd); raw = bytearray()
    for y in range(h):
        for x in range(w):
            for c in range(3):
                o = ((y * w + x) * ch + c) * sb
                if depth == 8: raw.append(pix[o])
                else: raw += bytes([pix[o + 1], pix[o]])
            raw += (b'\xff' if depth == 8 else b'\xff\xff')
    if flip: raw[2] ^= 1
    layout = 'rgba8' if depth == 8 else 'rgba64le'
    return mod.compare(png, bytes(raw), layout, w, h)
good = load(SRC); errs = []
for d, t in ((8, 2), (8, 6), (16, 2), (16, 6)):
    why, res = case(good, d, t)
    if why or res[1] != 0 or res[0] != 13 * 11 * 3: errs.append('equal case failed %s' % ((d, t, why, res),))
    why, res = case(good, d, t, flip=True)
    if why or res[1] != 1: errs.append('flip not seen %s' % ((d, t, why, res),))
if good.compare(make_png(2, 2, 8, 2, bytes(12), None), bytes(16), 'rgba8', 3, 2)[0] is None: errs.append('size mismatch accepted')
if good.compare(make_png(2, 2, 8, 2, bytes(12), None), bytes(32), 'rgba64le', 2, 2)[0] is None: errs.append('depth mismatch accepted')
MUT = {'no paeth': ('line[i] = (line[i] + paeth(a, prev[i], c)) & 255', 'line[i] = (line[i] + a) & 255'),
       'avg floor': ('(line[i - bpp] if i >= bpp else 0) + prev[i]) // 2', '(line[i - bpp] if i >= bpp else 0) + prev[i]) // 3'),
       'wrong endian': ('a = (row[o] << 8) | row[o + 1]', 'a = (row[o + 1] << 8) | row[o]'),
       'diff ignored': ('if a != b: diff += 1; mx = max(mx, abs(a - b))', 'pass'),
       'up wrong': ('line[i] = (line[i] + prev[i]) & 255', 'line[i] = line[i]')}
for n, (a, b) in MUT.items():
    assert a in SRC, n
    m = load(SRC.replace(a, b, 1)); bad = False
    try:
        for d, t in ((8, 2), (16, 2)):
            if case(m, d, t)[1][1] != 0 or case(m, d, t, flip=True)[1][1] != 1: bad = True
    except Exception: bad = True
    if not bad: errs.append('mutant not caught: ' + n)
if errs: print('FAIL', errs); sys.exit(1)
print('ok: png compare tool, 4 formats x 5 filters, %d mutants caught' % len(MUT))
