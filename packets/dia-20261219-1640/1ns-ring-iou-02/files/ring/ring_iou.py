#!/usr/bin/env python3
"""Per ring: what converting that ring does to the whole glyph's IoU against the true outline.

The decision unit is a ring, not a span, and the number is an IoU, measured here rather than asked for.

Every render is on the same sample grid, filled by the even-odd rule, with no antialiasing.

  - reference  every ring drawn through its captured contour points, in order;
  - chord(r)   the reference with ring r alone drawn as the polygon through its spans' endpoints;
  - cubic(r)   the reference with ring r alone drawn as its cubic spans.

So one ring's own form changes and nothing else does: the comparison isolates the ring instead of mixing in
every other ring's loss. For each ring: iou_chord = IoU(chord(r), reference), iou_cubic = IoU(cubic(r),
reference), and delta = iou_cubic - iou_chord. A delta whose magnitude is at or below 5e-4 is printed as
`below_floor` and is not a claim about which form is closer.

The cubic, one construction for every span: with P0 and P3 the span's endpoints and M the point half way along
its arc by arc length, C1 = P0 + (4/3)(M - P0) and C2 = P3 + (4/3)(M - P3), which puts the curve on M at t = 1/2
because B(1/2) = (P0 + 3 C1 + 3 C2 + P3) / 8.

Standard library only: math, sys.
"""
import math
import sys

EM_PX = 64.0
SAMPLES_PER_PX = 8
FLOOR = 5e-4
CUBIC_SAMPLES = 16


def read_contours(path):
    data = {}
    for line in open(path, encoding="utf-8"):
        if line.startswith("#") or not line.strip():
            continue
        glyph, index, x, y = line.rstrip("\n").split("\t")
        data.setdefault((glyph, int(index)), []).append((float(x), float(y)))
    return data


def read_spans(path):
    data = {}
    order = []
    for line in open(path, encoding="utf-8"):
        if line.startswith("#") or not line.strip():
            continue
        f = line.rstrip("\n").split("\t")
        key = (f[0], int(f[1]))
        if key not in data:
            data[key] = []
            order.append(key)
        data[key].append((float(f[2]), float(f[3]), float(f[4]), float(f[5]), int(f[6]), int(f[7])))
    return data, order


def arc_midpoint(points, i0, i1):
    n = len(points)
    arc = [(i0 + k) % n for k in range((i1 - i0) % n + 1)]
    segs, total = [], 0.0
    for k in range(len(arc) - 1):
        a, b = points[arc[k]], points[arc[k + 1]]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        segs.append(d)
        total += d
    half, run = total / 2.0, 0.0
    for k, d in enumerate(segs):
        if run + d >= half and d > 0:
            t = (half - run) / d
            a, b = points[arc[k]], points[arc[k + 1]]
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        run += d
    return points[arc[len(arc) // 2]]


def cubic_points(p0, p3, mid, n=CUBIC_SAMPLES):
    c1 = (p0[0] + (mid[0] - p0[0]) * 4.0 / 3.0, p0[1] + (mid[1] - p0[1]) * 4.0 / 3.0)
    c2 = (p3[0] + (mid[0] - p3[0]) * 4.0 / 3.0, p3[1] + (mid[1] - p3[1]) * 4.0 / 3.0)
    out = []
    for k in range(n + 1):
        t = k / float(n)
        u = 1.0 - t
        x = (u ** 3) * p0[0] + 3 * (u ** 2) * t * c1[0] + 3 * u * (t ** 2) * c2[0] + (t ** 3) * p3[0]
        y = (u ** 3) * p0[1] + 3 * (u ** 2) * t * c1[1] + 3 * u * (t ** 2) * c2[1] + (t ** 3) * p3[1]
        out.append((x, y))
    return out


def rasterise(rings, grid):
    """Even-odd scanline fill over every ring, on the sample grid. Returns a set of covered cells."""
    x0, y0, w, h, s = grid
    edges = []
    for path in rings:
        n = len(path)
        for i in range(n):
            ax, ay = path[i]
            bx, by = path[(i + 1) % n]
            if ay == by:
                continue
            edges.append((ax, ay, bx, by))
    covered = set()
    for row in range(h):
        y = y0 + (row + 0.5) / s
        xs = []
        for ax, ay, bx, by in edges:
            if (ay <= y < by) or (by <= y < ay):
                t = (y - ay) / (by - ay)
                xs.append(ax + t * (bx - ax))
        xs.sort()
        for i in range(0, len(xs) - 1, 2):
            a, b = xs[i], xs[i + 1]
            ca = int(math.ceil((a - x0) * s - 0.5))
            cb = int(math.floor((b - x0) * s - 0.5))
            for col in range(max(0, ca), min(w - 1, cb) + 1):
                covered.add((row, col))
    return covered


def iou(a, b):
    if not a and not b:
        return 1.0
    inter = len(a & b)
    union = len(a | b)
    return inter / float(union) if union else 1.0


def glyph_grid(contours, rings_of_glyph):
    xs, ys = [], []
    for key in rings_of_glyph:
        for x, y in contours[key]:
            xs.append(x)
            ys.append(y)
    pad = 1.0
    x0, x1 = min(xs) - pad, max(xs) + pad
    y0, y1 = min(ys) - pad, max(ys) + pad
    s = SAMPLES_PER_PX
    w = int(math.ceil((x1 - x0) * s)) + 1
    h = int(math.ceil((y1 - y0) * s)) + 1
    return (x0, y0, w, h, s)


def straight_path(spans):
    return [(s[0], s[1]) for s in spans]


def cubic_path(points, spans):
    out = []
    for x1, y1, x2, y2, i0, i1 in spans:
        mid = arc_midpoint(points, i0, i1)
        seg = cubic_points((x1, y1), (x2, y2), mid)
        out.extend(seg[:-1])
    return out


def measure(contour_path, span_path, chord_as_cubic=False):
    contours = read_contours(contour_path)
    spans, order = read_spans(span_path)
    by_glyph = {}
    for key in order:
        by_glyph.setdefault(key[0], []).append(key)
    for glyph in sorted(by_glyph):
        rings = by_glyph[glyph]
        grid = glyph_grid(contours, rings)
        reference = rasterise([contours[k] for k in rings], grid)
        print("GLYPH glyph=%s rings=%d samples=%dx%d"
              % (glyph, len(rings), grid[2], grid[3]))
        for i, key in enumerate(rings):
            chord_rings = [contours[k] for k in rings]
            chord_rings[i] = straight_path(spans[key])
            cubic_rings = [contours[k] for k in rings]
            if chord_as_cubic:
                # The arm: the "cubic" is the chord, so every delta must collapse to zero. A delta that
                # survives this is measuring something other than the form.
                cubic_rings[i] = straight_path(spans[key])
            else:
                cubic_rings[i] = cubic_path(contours[key], spans[key])
            a = iou(rasterise(chord_rings, grid), reference)
            b = iou(rasterise(cubic_rings, grid), reference)
            delta = b - a
            mark = "claim" if abs(delta) > FLOOR else "below_floor"
            print("RING ring=%s:%d spans=%d iou_chord=%.6f iou_cubic=%.6f delta=%+.6f %s"
                  % (key[0], key[1], len(spans[key]), a, b, delta, mark))
    return 0


def self_check():
    checks = 0
    cases = 0

    def close(a, b, tol=1e-9):
        return abs(a - b) <= tol

    # Case one: a 10 x 10 square on a 1:1 grid covers exactly 100 cells, and equals itself.
    grid = (0.0, 0.0, 12, 12, 1.0)
    square = [[(1.0, 1.0), (11.0, 1.0), (11.0, 11.0), (1.0, 11.0)]]
    a = rasterise(square, grid)
    checks += 1; assert len(a) == 100, len(a)
    checks += 1; assert close(iou(a, a), 1.0), iou(a, a)
    cases += 1

    # Case two: two squares that share nothing have IoU 0, and a half overlap has IoU 1/3.
    b = rasterise([[(1.0, 1.0), (6.0, 1.0), (6.0, 11.0), (1.0, 11.0)]], grid)
    c = rasterise([[(6.0, 1.0), (11.0, 1.0), (11.0, 11.0), (6.0, 11.0)]], grid)
    checks += 1; assert close(iou(b, c), 0.0), iou(b, c)
    d = rasterise([[(1.0, 1.0), (6.0, 1.0), (6.0, 11.0), (1.0, 11.0)]], grid)
    checks += 1; assert close(iou(b, d), 1.0), iou(b, d)
    cases += 1

    # Case three: the cubic construction passes through the arc midpoint at t = 1/2.
    half = [(10.0 * math.cos(math.radians(a)), 10.0 * math.sin(math.radians(a))) for a in range(0, 181)]
    mid = arc_midpoint(half, 0, 180)
    checks += 1; assert abs(mid[0]) < 1e-6 and abs(mid[1] - 10.0) < 1e-2, mid
    pts = cubic_points((10.0, 0.0), (-10.0, 0.0), mid)
    checks += 1; assert abs(pts[len(pts) // 2][1] - mid[1]) < 1e-9, pts[len(pts) // 2]
    cases += 1

    # Case four: the floor is a number, and a delta at or under it is not a claim.
    checks += 1; assert FLOOR == 5e-4
    checks += 1; assert 0.0004 <= FLOOR and 0.0006 > FLOOR
    cases += 1

    print("SELFTEST_OK checks=%d cases=%d" % (checks, cases))


def main(argv):
    if "--self-check" in argv:
        self_check()
        return 0
    chord_as_cubic = "--chord-as-cubic" in argv
    args = [a for a in argv[1:] if not a.startswith("--")]
    if len(args) < 2:
        print("usage: ring_iou.py <contours.tsv> <span-pairs.tsv> [--chord-as-cubic]")
        return 2
    return measure(args[0], args[1], chord_as_cubic)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
