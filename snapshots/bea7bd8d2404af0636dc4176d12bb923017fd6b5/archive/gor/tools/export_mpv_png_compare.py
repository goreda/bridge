#!/usr/bin/env python3
"""Independent check for the export renderer's PNG decode (199el item 1): decodes a PNG with stdlib zlib only (no ImageIO, no colour handling) and compares its samples
with the frame gor decoded from the same screenshot. Usage: export_mpv_png_compare.py probe.png probe-<rgba8|rgba64le>-<W>x<H>.raw
Prints ONE line: png-vs-frame: layout=... WxH samples=N differing=D maxAbs=M verdict=EQUAL|DIFFERENT|UNSUPPORTED. Reads each file once; one frame, no loops over files. Exit 0 = EQUAL."""
import re, struct, sys, zlib

def paeth(a, b, c):
    p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    return a if pa <= pb and pa <= pc else (b if pb <= pc else c)

def decode_png(data):
    if data[:8] != b'\x89PNG\r\n\x1a\n': raise ValueError('not a PNG')
    pos = 8; idat = b''; ihdr = None
    while pos < len(data):
        n, typ = struct.unpack('>I4s', data[pos:pos + 8]); body = data[pos + 8:pos + 8 + n]; pos += 12 + n
        if typ == b'IHDR': ihdr = struct.unpack('>IIBBBBB', body)
        elif typ == b'IDAT': idat += body
        elif typ == b'IEND': break
    if not ihdr: raise ValueError('no IHDR')
    w, h, depth, ctype, comp, filt, inter = ihdr
    if inter != 0 or comp != 0 or filt != 0: raise ValueError('interlaced or unknown method')
    ch = {2: 3, 6: 4}.get(ctype)
    if ch is None or depth not in (8, 16): raise ValueError('colour type %d depth %d' % (ctype, depth))
    bpp = ch * depth // 8; stride = w * bpp
    raw = zlib.decompress(idat); rows = []; prev = bytearray(stride); p = 0
    for _ in range(h):
        f = raw[p]; line = bytearray(raw[p + 1:p + 1 + stride]); p += 1 + stride
        if f == 1:
            for i in range(bpp, stride): line[i] = (line[i] + line[i - bpp]) & 255
        elif f == 2:
            for i in range(stride): line[i] = (line[i] + prev[i]) & 255
        elif f == 3:
            for i in range(stride): line[i] = (line[i] + ((line[i - bpp] if i >= bpp else 0) + prev[i]) // 2) & 255
        elif f == 4:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0; c = prev[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + paeth(a, prev[i], c)) & 255
        elif f != 0: raise ValueError('bad filter %d' % f)
        rows.append(line); prev = line
    return w, h, depth, ch, rows

def compare(png_bytes, raw_bytes, layout, w, h):
    pw, ph, depth, ch, rows = decode_png(png_bytes)
    if (pw, ph) != (w, h): return 'png %dx%d vs frame %dx%d' % (pw, ph, w, h), None
    if (layout == 'rgba8') != (depth == 8): return 'png depth %d vs layout %s' % (depth, layout), None
    n = diff = mx = 0; fb = 4 if depth == 8 else 8; sb = depth // 8
    if len(raw_bytes) != w * h * fb: return 'raw size %d != %d' % (len(raw_bytes), w * h * fb), None
    for y in range(h):
        row = rows[y]
        for x in range(w):
            for c in range(3):
                if depth == 8: a = row[x * ch + c]; b = raw_bytes[(y * w + x) * 4 + c]
                else:
                    o = (x * ch + c) * 2; a = (row[o] << 8) | row[o + 1]
                    q = (y * w + x) * 8 + c * 2; b = raw_bytes[q] | (raw_bytes[q + 1] << 8)
                n += 1
                if a != b: diff += 1; mx = max(mx, abs(a - b))
    return None, (n, diff, mx)

def main(argv):
    if len(argv) != 3: print('usage: export_mpv_png_compare.py probe.png probe-<layout>-<W>x<H>.raw'); return 2
    m = re.search(r'-(rgba8|rgba64le)-(\d+)x(\d+)\.raw$', argv[2])
    if not m: print('png-vs-frame: verdict=UNSUPPORTED reason=raw file name has no layout and size'); return 2
    layout, w, h = m.group(1), int(m.group(2)), int(m.group(3))
    try:
        why, res = compare(open(argv[1], 'rb').read(), open(argv[2], 'rb').read(), layout, w, h)
    except Exception as e:
        print('png-vs-frame: verdict=UNSUPPORTED reason=%s' % e); return 2
    if why: print('png-vs-frame: layout=%s %dx%d verdict=DIFFERENT reason=%s' % (layout, w, h, why)); return 1
    n, d, mx = res
    print('png-vs-frame: layout=%s %dx%d samples=%d differing=%d maxAbs=%d verdict=%s' % (layout, w, h, n, d, mx, 'EQUAL' if d == 0 else 'DIFFERENT'))
    return 0 if d == 0 else 1

if __name__ == '__main__': sys.exit(main(sys.argv))
