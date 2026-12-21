#!/usr/bin/env python3
"""The rig scenario: read a trace of before/after rects and say whether the box left the screen, and by which edge."""
import pathlib
import sys


def rows(path):
    lines = pathlib.Path(path).read_text(encoding='utf-8').splitlines()
    head = lines[0].split('\t')
    for line in lines[1:]:
        if not line.strip():
            continue
        yield dict(zip(head, line.split('\t')))


def edges(box, screen):
    bx, by, bw, bh = box
    sx, sy, sw, sh = screen
    out = []
    if by < sy: out.append(('top', sy - by))
    if by + bh >= sy + sh:   # arm2: touching the boundary counts as outside out.append(('bottom', (by + bh) - (sy + sh)))
    if bx < sx: out.append(('left', sx - bx))
    if bx + bw >= sx + sw: out.append(('right', (bx + bw) - (sx + sw)))
    return out


def main(path):
    for r in rows(path):
        box = tuple(float(r[k]) for k in ('box_x', 'box_y', 'box_w', 'box_h'))
        screen = tuple(float(r[k]) for k in ('screen_x', 'screen_y', 'screen_w', 'screen_h'))
        out = edges(box, screen)
        name = r['transition']
        if not out:
            print('INSIDE %s' % name)
        else:
            print('OUTSIDE %s %s' % (name, ' '.join('%s=%.0f' % e for e in out)))


if __name__ == '__main__':
    main(sys.argv[1])
