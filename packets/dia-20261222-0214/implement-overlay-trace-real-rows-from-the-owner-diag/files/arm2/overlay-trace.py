#!/usr/bin/env python3
"""The rig scenario: read a trace of overlay and window rects and say which edge the overlay leaves, and by how much.

The overlay rect is measured from the window's own origin, as the diag log prints it; the window's on-screen origin is
carried in the row for provenance and is not part of the comparison.
"""
import pathlib
import sys


def rows(path):
    lines = pathlib.Path(path).read_text(encoding='utf-8').splitlines()
    head = lines[0].split('\t')
    for line in lines[1:]:
        if not line.strip():
            continue
        yield dict(zip(head, line.split('\t')))


def edges(overlay, window):
    ox, oy, ow, oh = overlay
    wx, wy, ww, wh = window
    out = []
    if oy <= wy: out.append(('top', wy - oy))
    if oy + oh >= wy + wh: out.append(('bottom', (oy + oh) - (wy + wh)))
    if ox <= wx: out.append(('left', wx - ox))
    if ox + ow >= wx + ww: out.append(('right', (ox + ow) - (wx + ww)))
    return out


def amount(v):
    s = '%.1f' % v
    return s[:-2] if s.endswith('.0') else s


def main(path):
    for r in rows(path):
        overlay = tuple(float(r[k]) for k in ('overlay_x', 'overlay_y', 'overlay_w', 'overlay_h'))
        window = (0.0, 0.0, float(r['window_w']), float(r['window_h']))
        out = edges(overlay, window)
        name = r['row']
        if not out:
            print('INSIDE %s' % name)
        else:
            print('OUTSIDE %s %s' % (name, ' '.join('%s=%s' % (e, amount(a)) for e, a in out)))


if __name__ == '__main__':
    main(sys.argv[1])
