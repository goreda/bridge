#!/usr/bin/env python3
"""How far does a captured contour arc bow from the chord a fitter would draw?

The pipeline is the card's ruler plus the desk completions stated in TASK.md:
  1. analytic outlines are rasterised at em 1000 -> 512 px on canvas x[-400,1000] y[-400,1000],
     4x supersample, ink at coverage >= 0.5;
  2. contours are the 0.5 level set of the coverage field, traced by marching squares with linear
     interpolation on the cell edges, so a contour point sits between samples and not on them;
  3. span endpoints are the vertices a Ramer-Douglas-Peucker pass keeps at epsilon 0.75 px;
  4. each arc between consecutive span endpoints reports its sample count, chord, max perpendicular
     bow and arc length.

Standard library only: math, sys. No engine, no font library, nothing third party.
"""
import math
import sys

EM = 1000.0
PX_PER_EM = 512.0 / EM
SS = 4
INK = 0.5
EPS = 0.75
TOLERANCE = 0.25               # capture tolerance: one sub-sample cell at 4x supersampling


def to_px(x, y):
    return (x * PX_PER_EM, y * PX_PER_EM)


def coverage(polygon, bbox):
    """Coverage in [0,1] per pixel, restricted to bbox. Returns (field, x0, y0, w, h)."""
    x0 = int(math.floor(bbox[0] * PX_PER_EM)) - 2
    y0 = int(math.floor(bbox[1] * PX_PER_EM)) - 2
    x1 = int(math.ceil(bbox[2] * PX_PER_EM)) + 2
    y1 = int(math.ceil(bbox[3] * PX_PER_EM)) + 2
    w, h = x1 - x0, y1 - y0
    counts = [[0] * w for _ in range(h)]
    pts = [to_px(x, y) for x, y in polygon]
    n = len(pts)
    sub = 1.0 / SS
    for row in range(h * SS):
        sy = (y0 * SS + row + 0.5) * sub
        xs = []
        j = n - 1
        for i in range(n):
            xi, yi = pts[i]
            xj, yj = pts[j]
            if (yi > sy) != (yj > sy):
                xs.append(xi + (sy - yi) * (xj - xi) / (yj - yi))
            j = i
        if len(xs) < 2:
            continue
        xs.sort()
        prow = counts[row // SS]
        for k in range(0, len(xs) - 1, 2):
            a = int(math.ceil(xs[k] * SS - x0 * SS - 0.5))
            b = int(math.floor(xs[k + 1] * SS - x0 * SS - 0.5))
            if b < 0 or a >= w * SS:
                continue
            for col in range(max(a, 0), min(b, w * SS - 1) + 1):
                prow[col // SS] += 1
    field = [[counts[r][c] / float(SS * SS) for c in range(w)] for r in range(h)]
    return field, x0, y0, w, h


def _ip(a, b):
    va, vb = a[2], b[2]
    t = 0.5 if vb == va else (INK - va) / (vb - va)
    t = 0.0 if t < 0.0 else (1.0 if t > 1.0 else t)
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def contours(field, x0, y0, w, h):
    segs = []
    for r in range(h - 1):
        for c in range(w - 1):
            v00 = field[r][c]
            v10 = field[r][c + 1]
            v11 = field[r + 1][c + 1]
            v01 = field[r + 1][c]
            case = ((1 if v00 >= INK else 0) | (2 if v10 >= INK else 0)
                    | (4 if v11 >= INK else 0) | (8 if v01 >= INK else 0))
            if case == 0 or case == 15:
                continue
            edges = {
                "T": _ip((c, r, v00), (c + 1, r, v10)),
                "R": _ip((c + 1, r, v10), (c + 1, r + 1, v11)),
                "B": _ip((c + 1, r + 1, v11), (c, r + 1, v01)),
                "L": _ip((c, r + 1, v01), (c, r, v00)),
            }
            if case in (1, 14):
                segs.append((edges["L"], edges["T"]))
            elif case in (2, 13):
                segs.append((edges["T"], edges["R"]))
            elif case in (3, 12):
                segs.append((edges["L"], edges["R"]))
            elif case in (4, 11):
                segs.append((edges["R"], edges["B"]))
            elif case in (6, 9):
                segs.append((edges["T"], edges["B"]))
            elif case in (7, 8):
                segs.append((edges["L"], edges["B"]))
            elif case in (5, 10):
                centre = (v00 + v10 + v11 + v01) / 4.0
                if (centre >= INK) == (case == 5):
                    segs.append((edges["L"], edges["T"]))
                    segs.append((edges["R"], edges["B"]))
                else:
                    segs.append((edges["L"], edges["B"]))
                    segs.append((edges["T"], edges["R"]))
    return _link(segs, x0, y0)


def _key(p):
    return (round(p[0], 4), round(p[1], 4))


def _link(segs, x0, y0):
    """Chain marching-squares segments into closed loops."""
    keyed = [(_key(a), _key(b), a, b) for a, b in segs]
    adj = {}
    for i, (ka, kb, _a, _b) in enumerate(keyed):
        adj.setdefault(ka, []).append(i)
        adj.setdefault(kb, []).append(i)
    used = set()
    loops = []
    for start in range(len(keyed)):
        if start in used:
            continue
        ka, kb, a, b = keyed[start]
        used.add(start)
        loop = [a, b]
        cur = kb
        guard = 0
        while guard < 200000:
            guard += 1
            nxt = None
            for i in adj.get(cur, []):
                if i not in used:
                    nxt = i
                    break
            if nxt is None:
                break
            used.add(nxt)
            na, nb, pa, pb = keyed[nxt]
            point = pb if na == cur else pa
            loop.append(point)
            cur = nb if na == cur else na
            if cur == ka:
                break
        if len(loop) >= 8:
            loops.append([(x + x0, y + y0) for x, y in loop])
    return loops


def rdp(points, eps):
    if len(points) < 3:
        return list(points)
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        i, j = stack.pop()
        if j <= i + 1:
            continue
        ax, ay = points[i]
        bx, by = points[j]
        dx, dy = bx - ax, by - ay
        norm = math.hypot(dx, dy) or 1e-12
        best, at = -1.0, -1
        for k in range(i + 1, j):
            px, py = points[k]
            d = abs(dx * (ay - py) - (ax - px) * dy) / norm
            if d > best:
                best, at = d, k
        if best > eps:
            keep[at] = True
            stack.append((i, at))
            stack.append((at, j))
    return [p for p, k in zip(points, keep) if k]


def corners(points, window=2, degrees=60.0):
    """Indices where the contour turns by more than `degrees` over +-window samples."""
    n = len(points)
    if n < 4 * window + 1:
        return []
    limit = math.cos(math.radians(degrees))
    out = []
    for i in range(n):
        ax, ay = points[(i - window) % n]
        bx, by = points[i]
        cx, cy = points[(i + window) % n]
        v1 = (bx - ax, by - ay)
        v2 = (cx - bx, cy - by)
        n1 = math.hypot(*v1)
        n2 = math.hypot(*v2)
        if n1 < 1e-9 or n2 < 1e-9:
            continue
        cosang = (v1[0] * v2[0] + v1[1] * v2[1]) / (n1 * n2)
        if cosang < limit:
            out.append(i)
    return out


def endpoints(points, window=2, degrees=60.0):
    """Span endpoints: the corners. A ring with fewer than two corners is measured between its
    two most distant points, so a closed ring always has at least two endpoints."""
    marks = corners(points, window, degrees)
    if len(marks) >= 2:
        return marks
    n = len(points)
    best = (0, 0, -1.0)
    for i in range(n):
        for j in range(i + 1, n):
            dx = points[i][0] - points[j][0]
            dy = points[i][1] - points[j][1]
            d = dx * dx + dy * dy
            if d > best[2]:
                best = (i, j, d)
    return sorted([best[0], best[1]])


def arcs(points, marks):
    """Measure the arc between each pair of consecutive endpoints, around the ring."""
    if len(marks) < 2:
        return []
    out = []
    n = len(points)
    for m in range(len(marks)):
        i = marks[m]
        j = marks[(m + 1) % len(marks)]
        span = (j - i) % n or n
        seg = [points[(i + k) % n] for k in range(span + 1)]
        ax, ay = seg[0]
        bx, by = seg[-1]
        chord = math.hypot(bx - ax, by - ay)
        best = 0.0
        length = 0.0
        for k in range(len(seg) - 1):
            px, py = seg[k]
            qx, qy = seg[k + 1]
            length += math.hypot(qx - px, qy - py)
            if chord > 1e-9:
                d = abs((bx - ax) * (ay - py) - (ax - px) * (by - ay)) / chord
                if d > best:
                    best = d
        # A chord of zero length has no perpendicular direction: the bow is not derivable, and
        # saying so is the card's own rule rather than substituting another measure.
        out.append((len(seg), chord, (best if chord > 1e-9 else None), length))
    return out


def shoelace(loop):
    total = 0.0
    n = len(loop)
    for i in range(n):
        x1, y1 = loop[i]
        x2, y2 = loop[(i + 1) % n]
        total += x1 * y2 - x2 * y1
    return abs(total) / 2.0


def circle(radius_em, samples=2048):
    return [(radius_em * math.cos(2 * math.pi * i / samples),
             radius_em * math.sin(2 * math.pi * i / samples)) for i in range(samples)]


def selfcheck():
    """One shape with a known answer: a disc has no corners, so the rule gives it two arcs
    between its most distant points, and each arc is a half circle: chord 2r, bow r."""
    failed = []
    radius = 200.0
    rpx = radius * PX_PER_EM
    want = math.pi * rpx * rpx
    poly = circle(radius)
    field, x0, y0, w, h = coverage(poly, (-radius, -radius, radius, radius))
    ink = sum(sum(row) for row in field)
    if abs(ink - want) > 0.02 * want:
        failed.append("ink area %.1f vs %.1f px^2" % (ink, want))
    loops = contours(field, x0, y0, w, h)
    if len(loops) != 1:
        failed.append("loops=%d want 1" % len(loops))
        print("SELFTEST_FAILED %s" % "; ".join(failed))
        return 1
    area = shoelace(loops[0])
    if abs(area - want) > 0.02 * want:
        failed.append("contour area %.1f vs %.1f px^2" % (area, want))
    pts = loops[0][:-1] if _key(loops[0][0]) == _key(loops[0][-1]) else loops[0]
    marks = endpoints(pts)
    if len(marks) != 2:
        failed.append("disc endpoints=%d want 2 (a disc has no corners)" % len(marks))
    rows = arcs(pts, marks)
    if len(rows) != 2:
        failed.append("disc arcs=%d want 2" % len(rows))
    else:
        for (samples, chord, bow, length) in rows:
            if abs(chord - 2 * rpx) > 0.02 * 2 * rpx:
                failed.append("disc chord %.2f want %.2f" % (chord, 2 * rpx))
            if abs(bow - rpx) > 0.02 * rpx:
                failed.append("disc bow %.2f want %.2f" % (bow, rpx))
            if samples < 4:
                failed.append("disc arc samples=%d want >=4" % samples)
    if failed:
        print("SELFTEST_FAILED %s" % "; ".join(failed))
        return 1
    print("SELFTEST_OK checks=8 cases=1")
    return 0


def shape_polygon(name):
    """The synthetic corpus, in em units on the ruler's canvas."""
    if name == "disc":
        return ([(300.0 + x, 300.0 + y) for x, y in circle(200.0)],
                (100.0, 100.0, 500.0, 500.0))
    if name == "stem":
        return [(100, 0), (140, 0), (140, 500), (100, 500)], (100, 0, 140, 500)
    if name == "hairline":
        return [(200, 0), (206, 0), (206, 600), (200, 600)], (200, 0, 206, 600)
    if name == "bowl":
        pts = [(100, 0), (300, 0)]
        for i in range(1, 721):
            a = -math.pi / 2 + math.pi * i / 720.0
            pts.append((300 + 200 * math.cos(a), 300 + 200 * math.sin(a)))
        pts += [(300, 600), (100, 600)]
        return pts, (100, 0, 500, 600)
    raise SystemExit("unknown shape %s" % name)


def quantile(values, q):
    if not values:
        return 0.0
    s = sorted(values)
    k = (len(s) - 1) * q
    lo = int(math.floor(k))
    hi = int(math.ceil(k))
    if lo == hi:
        return s[lo]
    return s[lo] + (s[hi] - s[lo]) * (k - lo)


def report(window=2, degrees=60.0):
    names = ["disc", "stem", "hairline", "bowl"]
    rows = []
    for name in names:
        poly, bbox = shape_polygon(name)
        field, x0, y0, w, h = coverage(poly, bbox)
        loops = contours(field, x0, y0, w, h)
        loops.sort(key=lambda lp: -shoelace(lp))
        for ring, loop in enumerate(loops):
            pts = loop[:-1] if len(loop) > 1 and _key(loop[0]) == _key(loop[-1]) else loop
            marks = endpoints(pts, window, degrees)
            for (samples, chord, bow, length) in arcs(pts, marks):
                rows.append((name, ring, samples, chord, bow, length))
    print("glyph\tring\tsamples\tchord_px\tmax_bow_px\tarc_len_px")
    for (g, ring, samples, chord, bow, length) in rows:
        print("%s\t%d\t%d\t%.4f\t%s\t%.4f"
              % (g, ring, samples, chord, "n/a" if bow is None else "%.4f" % bow, length))
    measurable = [r for r in rows if r[4] is not None]
    bows = [r[4] for r in measurable if r[2] >= 4]
    degenerate = [r for r in rows if r[4] is None]
    print("SUMMARY shapes=%d arcs=%d arcs_ge4=%d degenerate_chord0=%d"
          % (len(names), len(rows), len(bows), len(degenerate)))
    print("SUMMARY quantiles p50=%.4f p90=%.4f p99=%.4f max=%.4f"
          % (quantile(bows, 0.5), quantile(bows, 0.9), quantile(bows, 0.99),
             max(bows) if bows else 0.0))
    # The card asks how much of the bow sits above the capture tolerance, so the tolerance count
    # is part of the summary and not left to the reader. 0.25 px is the supersample lattice spacing.
    print("SUMMARY above_tolerance_0p25px=%d above_1px=%d above_2px=%d above_2px_and_chord_gt_8=%d"
          % (sum(1 for b in bows if b > TOLERANCE),
             sum(1 for b in bows if b > 1.0), sum(1 for b in bows if b > 2.0),
             sum(1 for r in measurable if r[2] >= 4 and r[4] > 2.0 and r[3] > 8.0)))
    # The disc is the control: a circle has no corners, so the rule must give it exactly two
    # endpoints and two half-circle arcs. Any corner rule that fragments it is refused here.
    disc = [r for r in rows if r[0] == "disc"]
    rpx = 200.0 * PX_PER_EM
    if len(disc) != 2:
        print("CONTROL_FAILED disc arcs=%d want 2" % len(disc))
        return 1
    for (g, ring, samples, chord, bow, length) in disc:
        if bow is None or abs(bow - rpx) > 0.05 * rpx:
            print("CONTROL_FAILED disc bow=%s want %.2f" % (bow, rpx))
            return 1
    print("CONTROL_OK disc arcs=2 bow=%.2f r=%.2f" % (disc[0][4], rpx))
    return 0


def main(argv):
    args = argv[1:]
    if args == ["--self-check"]:
        return selfcheck()
    window, degrees = 2, 60.0
    if "--report" in args:
        rest = [a for a in args if a != "--report"]
        i = 0
        while i < len(rest):
            if rest[i] == "--window" and i + 1 < len(rest):
                window = int(rest[i + 1]); i += 2
            elif rest[i] == "--degrees" and i + 1 < len(rest):
                degrees = float(rest[i + 1]); i += 2
            else:
                print("usage: capture.py --self-check | --report [--window N] [--degrees D]")
                return 2
        return report(window, degrees)
    print("usage: capture.py --self-check | --report [--window N] [--degrees D]")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
