#!/usr/bin/env python3
"""How far is each straight span from the contour it replaces, as bow x chord?

The rule under test, in the words the 1ns side uses for it: a span that is to be emitted as a straight
line stays a straight line only while bow x chord is at or below a threshold, and above that threshold it is
emitted as a cubic. The desk's number for that threshold is 160 px^2. This card does not ask anyone to
confirm 160: it measures the quantity the threshold is a function of, per span, so the threshold can be
derived from the measurement instead of taken from the desk.

What is measured here, and nothing else:

  - the chord of a span is the distance between the two endpoints the span row names;
  - the bow is the largest perpendicular distance from the span's interior arc points to the chord line. The
    two endpoints are not interior and are not counted. This is the same bow the landed deviation card
    measured, and the quantiles it prints are checked against that card's published numbers;
  - the product is bow x chord, in px^2 at the capture's em size of 64 px.

What this file does not do: it does not draw anything, so it reports no IoU. The conversion and the IoU are the
lab's half of the card, and the construction they are asked to use is stated in TASK.md and checked here:
a cubic through the arc's midpoint at t = 1/2 has control points
    C1 = P0 + (4/3)(M - P0),  C2 = P3 + (4/3)(M - P3)
where M is the point half way along the arc by arc length. --self-check proves that construction lands on M.

Standard library only: math, sys.
"""
import math
import sys

THRESHOLD = 160.0
BAND = (158.0, 317.0)


def read_contours(path):
    data = {}
    for line in open(path, encoding='utf-8'):
        if line.startswith('#') or not line.strip():
            continue
        glyph, index, x, y = line.rstrip('\n').split('\t')
        data.setdefault((glyph, int(index)), []).append((float(x), float(y)))
    return data


def read_spans(path):
    out = []
    for line in open(path, encoding='utf-8'):
        if line.startswith('#') or not line.strip():
            continue
        f = line.rstrip('\n').split('\t')
        out.append((f[0], int(f[1]), float(f[2]), float(f[3]), float(f[4]), float(f[5]),
                    int(f[6]), int(f[7])))
    return out


def arc_indices(i0, i1, n):
    return [(i0 + k) % n for k in range((i1 - i0) % n + 1)]


def bow(points, arc, ax, ay, bx, by, chord_only=False):
    dx, dy = bx - ax, by - ay
    length = math.hypot(dx, dy)
    if length < 1e-12:
        return None
    if chord_only:
        # The defect this card's red arm exists to expose: the arc replaced by the chord standing in for it.
        return 0.0
    best = 0.0
    for idx in arc[1:-1]:
        px, py = points[idx]
        d = abs(dx * (ay - py) - (ax - px) * dy) / length
        if d > best:
            best = d
    return best


def midpoint_by_arc_length(points, arc):
    total = 0.0
    segs = []
    for k in range(len(arc) - 1):
        a, b = points[arc[k]], points[arc[k + 1]]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        segs.append(d)
        total += d
    half = total / 2.0
    run = 0.0
    for k, d in enumerate(segs):
        if run + d >= half and d > 0:
            t = (half - run) / d
            a, b = points[arc[k]], points[arc[k + 1]]
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        run += d
    return points[arc[len(arc) // 2]]


def cubic_controls(p0, p3, mid):
    """The cubic that passes through the arc midpoint at t = 1/2.

    B(1/2) = (P0 + 3 C1 + 3 C2 + P3) / 8, so with C1 and C2 placed the same fraction of the way from their
    endpoint to M the fraction has to be 4/3 for B(1/2) to land on M. The 2/3 that looks natural puts the
    curve at (P0 + P3 + 2M)/4 instead, which is the midpoint of the chord, not of the arc.
    """
    c1 = (p0[0] + (mid[0] - p0[0]) * 4.0 / 3.0, p0[1] + (mid[1] - p0[1]) * 4.0 / 3.0)
    c2 = (p3[0] + (mid[0] - p3[0]) * 4.0 / 3.0, p3[1] + (mid[1] - p3[1]) * 4.0 / 3.0)
    return c1, c2


def bezier(p0, c1, c2, p3, t):
    u = 1.0 - t
    x = (u ** 3) * p0[0] + 3 * (u ** 2) * t * c1[0] + 3 * u * (t ** 2) * c2[0] + (t ** 3) * p3[0]
    y = (u ** 3) * p0[1] + 3 * (u ** 2) * t * c1[1] + 3 * u * (t ** 2) * c2[1] + (t ** 3) * p3[1]
    return (x, y)


def quantile(values, q):
    if not values:
        return 0.0
    s = sorted(values)
    k = (len(s) - 1) * q
    lo, hi = int(math.floor(k)), int(math.ceil(k))
    if lo == hi:
        return s[lo]
    return s[lo] + (s[hi] - s[lo]) * (k - lo)


def self_check():
    checks = 0
    cases = 0

    def close(a, b, tol=1e-3):
        return abs(a - b) <= tol

    # Case one: a half circle of radius 10, chord 20, bow 10, product 200.
    pts = [(10.0 * math.cos(math.radians(a)), 10.0 * math.sin(math.radians(a))) for a in range(0, 181)]
    arc = list(range(len(pts)))
    b = bow(pts, arc, 10.0, 0.0, -10.0, 0.0)
    chord = math.hypot(-10.0 - 10.0, 0.0)
    checks += 1; assert close(b, 10.0), b
    checks += 1; assert close(chord, 20.0), chord
    checks += 1; assert close(b * chord, 200.0), b * chord
    checks += 1; assert b * chord > THRESHOLD
    checks += 1; assert BAND[0] <= b * chord <= BAND[1]
    cases += 1

    # Case two: a straight run, no bow, product zero.
    line = [(float(i), 0.0) for i in range(0, 11)]
    b2 = bow(line, list(range(len(line))), 0.0, 0.0, 10.0, 0.0)
    checks += 1; assert close(b2, 0.0), b2
    checks += 1; assert b2 * 10.0 <= THRESHOLD
    cases += 1

    # Case three: a quarter circle, sagitta 10 - 10/sqrt(2), product below the threshold.
    q = [(10.0 * math.cos(math.radians(a)), 10.0 * math.sin(math.radians(a))) for a in range(0, 91)]
    b3 = bow(q, list(range(len(q))), 10.0, 0.0, 0.0, 10.0)
    sag = 10.0 - 10.0 / math.sqrt(2.0)
    checks += 1; assert close(b3, sag, 1e-2), (b3, sag)
    checks += 1; assert b3 * math.hypot(10.0, 10.0) < THRESHOLD
    cases += 1

    # Case four: the cubic construction lands on the arc midpoint at t = 1/2.
    mid = midpoint_by_arc_length(pts, arc)
    checks += 1; assert close(mid[0], 0.0, 1e-6) and close(mid[1], 10.0, 1e-2), mid
    c1, c2 = cubic_controls((10.0, 0.0), (-10.0, 0.0), mid)
    hit = bezier((10.0, 0.0), c1, c2, (-10.0, 0.0), 0.5)
    checks += 1; assert close(hit[0], mid[0], 1e-9) and close(hit[1], mid[1], 1e-9), hit
    cases += 1

    print("SELFTEST_OK checks=%d cases=%d" % (checks, cases))


def measure(contour_path, span_path, threshold, band, chord_only):
    contours = read_contours(contour_path)
    spans = read_spans(span_path)
    rows = []
    ordinal = {}
    for glyph, ring, x1, y1, x2, y2, i0, i1 in spans:
        key = (glyph, ring)
        n = ordinal.get(key, 0)
        ordinal[key] = n + 1
        points = contours[key]
        arc = arc_indices(i0, i1, len(points))
        b = bow(points, arc, x1, y1, x2, y2, chord_only)
        chord = math.hypot(x2 - x1, y2 - y1)
        rows.append((glyph, ring, n, i0, i1, b, chord, b * chord if b is not None else None))
    print("SPANS total=%d" % len(rows))
    measurable = [r for r in rows if r[7] is not None]
    above = [r for r in measurable if r[7] > threshold]
    inside = [r for r in measurable if band[0] <= r[7] <= band[1]]

    def tag(r):
        return "%s:%d#%d" % (r[0], r[1], r[2])

    print("LINE_THRESHOLD px2=%.4f above=%d spans=%s"
          % (threshold, len(above), ",".join(tag(r) for r in sorted(above, key=lambda r: -r[7])) or "none"))
    print("LINE_BAND lo=%.4f hi=%.4f inside=%d spans=%s"
          % (band[0], band[1], len(inside),
             ",".join(tag(r) for r in sorted(inside, key=lambda r: -r[7])) or "none"))
    for r in sorted(measurable, key=lambda r: -r[7]):
        print("LINE_PRODUCT span=%s i0=%d i1=%d bow=%.4f chord=%.4f product=%.4f"
              % (tag(r), r[3], r[4], r[5], r[6], r[7]))
    bows = [r[5] for r in measurable]
    print("BOW quantiles p50=%.4f p90=%.4f p99=%.4f max=%.4f mean=%.4f"
          % (quantile(bows, 0.50), quantile(bows, 0.90), quantile(bows, 0.99),
             max(bows) if bows else 0.0, sum(bows) / len(bows) if bows else 0.0))
    return 0


def main(argv):
    if "--self-check" in argv:
        self_check()
        return 0
    chord_only = False
    threshold, band = THRESHOLD, BAND
    args = []
    i = 1
    while i < len(argv):
        a = argv[i]
        if a == "--threshold":
            threshold = float(argv[i + 1])
            i += 2
            continue
        if a == "--band":
            band = (float(argv[i + 1]), float(argv[i + 2]))
            i += 3
            continue
        if a == "--chord-only":
            chord_only = True
            i += 1
            continue
        if a == "--self-check":
            i += 1
            continue
        args.append(a)
        i += 1
    if len(args) != 2:
        print("usage: line_rule.py <contours.tsv> <span-pairs.tsv> [--threshold N] [--band LO HI] "
              "[--chord-only] | --self-check")
        return 2
    return measure(args[0], args[1], threshold, band, chord_only)


if __name__ == '__main__':
    sys.exit(main(sys.argv))
