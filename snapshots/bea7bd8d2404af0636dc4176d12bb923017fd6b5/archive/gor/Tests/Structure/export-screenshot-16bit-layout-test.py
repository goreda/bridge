#!/usr/bin/env python3
"""Real 16-bit PNG (written by ffmpeg, parsed here) through a Python model of decodePNG's sample mapping, for both CGImage byte orders ImageIO can report
(byteOrder16Little / default-or-big), then through ffmpeg x265 10-bit. Linux model only: ImageIO itself is NOT_RUN (Darwin). Exit 2 = NOT_RUN (no ffmpeg)."""
import os, re, struct, subprocess, sys, tempfile, zlib
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src = open(os.path.join(ROOT, 'Sources/gor/Export/MpvSource.swift')).read()
if subprocess.run(['which', 'ffmpeg'], capture_output=True).returncode:
    print('NOT_RUN: no ffmpeg'); sys.exit(2)
d = tempfile.mkdtemp(); png = d + '/s.png'
w, h = 128, 64
raw = bytes((x * 4099 + y * 311 + c * 7001) & 0xFF for y in range(h) for x in range(w) for c in range(6))  # rgb48be input bytes
open(d + '/in.rgb', 'wb').write(raw)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb48be', '-s', f'{w}x{h}', '-i', d + '/in.rgb', '-pix_fmt', 'rgb48be', png], check=True)
b = open(png, 'rb').read(); pos = 8; idat = b''; ihdr = None
while pos < len(b):
    n, t = struct.unpack('>I4s', b[pos:pos + 8]); body = b[pos + 8:pos + 8 + n]; pos += 12 + n
    if t == b'IHDR': ihdr = struct.unpack('>IIBBBBB', body)
    if t == b'IDAT': idat += body
assert ihdr[2] == 16 and ihdr[3] == 2, ihdr   # 16-bit RGB truecolor on disk
z = zlib.decompress(idat); st = w * 6; rows = []; prev = bytearray(st)
for y in range(h):
    f = z[y * (st + 1)]; r = bytearray(z[y * (st + 1) + 1:(y + 1) * (st + 1)])
    for i in range(st):
        a = r[i - 6] if i >= 6 else 0; up = prev[i]; c = prev[i - 6] if i >= 6 else 0
        if f == 1: r[i] = (r[i] + a) & 255
        elif f == 2: r[i] = (r[i] + up) & 255
        elif f == 3: r[i] = (r[i] + (a + up) // 2) & 255
        elif f == 4:
            p = a + up - c; pa, pb, pc = abs(p - a), abs(p - up), abs(p - c)
            r[i] = (r[i] + (a if pa <= pb and pa <= pc else up if pb <= pc else c)) & 255
    rows.append(bytes(r)); prev = r
disk = b''.join(rows)
assert disk == raw, 'PNG samples on disk are big-endian and equal the rgb48be input'
def mem(order, alpha):  # what a CGImage data provider holds, per layout
    out = bytearray()
    for i in range(0, len(disk), 6):
        px = [disk[i:i + 2], disk[i + 2:i + 4], disk[i + 4:i + 6]]
        if order == 'little': px = [s[::-1] for s in px]
        if alpha: px = px + [b'\xff\xff']
        out += b''.join(px)
    return bytes(out)
def decode(m, ch, little, swap=True):  # mirror of the Swift loop: output little-endian RGBA64
    out = bytearray()
    for i in range(0, len(m), ch * 2):
        for c in range(3):
            s = m[i + c * 2:i + c * 2 + 2]; out += (s if little else s[::-1]) if swap else s
        out += b'\xff\xff'
    return bytes(out)
want = bytes(sum(([disk[i + c * 2 + 1], disk[i + c * 2]] for c in range(3)), [])[0:0]) if False else b''.join(disk[i + 1:i + 2] + disk[i:i + 1] + disk[i + 3:i + 4] + disk[i + 2:i + 3] + disk[i + 5:i + 6] + disk[i + 4:i + 5] + b'\xff\xff' for i in range(0, len(disk), 6))
fails = []
for order, little in (('little', True), ('big', False)):
    for alpha in (False, True):
        if decode(mem(order, alpha), 4 if alpha else 3, little) != want: fails.append(('model', order, alpha))
# mutants: wrong assumption must differ (the 14:16 failure class: treating little-endian memory as big-endian)
assert decode(mem('little', True), 4, False) != want, 'mutant must be detected'
assert decode(mem('big', True), 4, True) != want
# source pins
for pin in ['order == .byteOrder16Little', 'little ? s[0] : s[1]', 'byteOrder=\\(order.rawValue)']:
    if pin not in src: fails.append(('pin', pin))
if 'is not big-endian' in src: fails.append(('old refusal still present',))
# walk: RGBA64LE -> x265 10-bit as the encoder does (ffmpeg stand-in; the app's own encode backend is NOT_RUN here)
big = want * 1
fr = bytes(big) * 1
open(d + '/f.rgba64', 'wb').write(fr * 3)
r = subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba64le', '-s', f'{w}x{h}', '-i', d + '/f.rgba64', '-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p10le',
                    '-c:v', 'libx265', '-x265-params', 'log-level=error', d + '/o.mov'], capture_output=True, text=True)
if r.returncode: fails.append(('x265 encode', r.stderr[-200:]))
if fails: print('FAIL', fails); sys.exit(1)
print('PASS 16-bit layout model (4 layouts) + 2 mutants + pins + rgba64le->x265 10-bit encode on Linux ffmpeg; ImageIO/Swift/app encoder NOT_RUN')
