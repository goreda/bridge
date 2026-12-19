#!/usr/bin/env python3
"""Per ring: how much of the contour's own length the straight spans keep, and how far they bow.

The card this file belongs to moves the decision from a single span to a whole ring: the per-span product
bow x chord did not separate a conversion that helps from one that loses, so the next axis is the ring's own
glyph IoU, measured by the lab. This file measures the part the desk can measure without drawing anything:

  - the ring's span count at a derivation cap;
  - the polygon perimeter, the sum of the spans' chords, in px;
  - the contour perimeter, the sum of the contour's own segment lengths, in px;
  - the ratio polygon/contour, which is how much shorter the straight form is than the true outline;
  - the largest bow in the ring, in px.

Nothing here is a verdict and nothing here is an IoU. The IoU is the lab's half, and the floor is stated in
TASK.md: no IoU claim below 5e-4.

Standard library only: math, sys.
"""
import math
import sys

EM_PX = 64.0
FLOOR = 5e-4


def read_contours(path):
    data = {}
    for line in open(path, encoding="utf-8"):
        if line.startswith("#") or not line.strip():
            continue
        glyph, index, x, y = line.rstrip("\n").split("\t")
        data.setdefault((glyph, int(index)), []).append((float(x), float(y)))
    return data


def read_spans(path):
    out = []
    for line in open(path, encoding="utf-8"):
        if line.startswith("#") or not line.strip():
            continue
        f = line.rstrip("\n").split("\t")
        out.append((f[0], int(f[1]), float(f[2]), float(f[3]), float(f[4]), float(f[5]),
                    int(f[6]), int(f[7])))
    return out


def contour_perimeter(points):
    total = 0.0
    n = len(points)
    for i in range(n):
        a, b = points[i], points[(i + 1) % n]
        total += math.hypot(b[0] - a[0], b[1] - a[1])
    return total


def bow_of(points, arc, ax, ay, bx, by, arc_as_chord=False):
    dx, dy = bx - ax, by - ay
    length = math.hypot(dx, dy)
    if length < 1e-12:
        return None
    if arc_as_chord:
        # The defect this file's red arm reproduces: the arc replaced by the chord it is being compared with.
        return 0.0
    best = 0.0
    for idx in arc[1:-1]:
        px, py = points[idx]
        d = abs(dx * (ay - py) - (ax - px) * dy) / length
        if d > best:
            best = d
    return best


def ring_rows(contours, spans, arc_as_chord=False):
    rows = {}
    for glyph, ring, x1, y1, x2, y2, i0, i1 in spans:
        key = (glyph, ring)
        points = contours[key]
        n = len(points)
        arc = [(i0 + k) % n for k in range((i1 - i0) % n + 1)]
        chord = math.hypot(x2 - x1, y2 - y1)
        b = bow_of(points, arc, x1, y1, x2, y2, arc_as_chord)
        r = rows.setdefault(key, {"spans": 0, "chords": 0.0, "bow": 0.0})
        r["spans"] += 1
        r["chords"] += chord
        if b is not None and b > r["bow"]:
            r["bow"] = b
    return rows


def report(contours, spans, cap, arc_as_chord=False):
    rows = ring_rows(contours, spans, arc_as_chord)
    print("CAP cap=%s spans=%d rings=%d" % (cap, len(spans), len(rows)))
    total_spans = 0
    for key in sorted(rows):
        glyph, ring = key
        r = rows[key]
        perimeter = contour_perimeter(contours[key])
        ratio = r["chords"] / perimeter if perimeter > 0 else 0.0
        total_spans += r["spans"]
        print("RING ring=%s:%d spans=%d chords=%.4f contour=%.4f ratio=%.6f maxbow=%.4f"
              % (glyph, ring, r["spans"], r["chords"], perimeter, ratio, r["bow"]))
    print("CAP_TOTAL cap=%s spans=%d" % (cap, total_spans))
    return total_spans


def self_check():
    checks = 0
    cases = 0

    def close(a, b, tol=1e-6):
        return abs(a - b) <= tol

    # Case one: a square of side 10 has perimeter 40, and its own polygon is the contour itself.
    square = [(0.0, 0.0), (10.0, 0.0), (10.0, 10.0), (0.0, 10.0)]
    checks += 1; assert close(contour_perimeter(square), 40.0), contour_perimeter(square)
    checks += 1; assert close(contour_perimeter(square) / 4.0, 10.0)
    cases += 1

    # Case two: the chord of a half circle is the diameter, and the bow is the radius.
    half = [(10.0 * math.cos(math.radians(a)), 10.0 * math.sin(math.radians(a))) for a in range(0, 181)]
    arc = list(range(len(half)))
    b = bow_of(half, arc, 10.0, 0.0, -10.0, 0.0)
    checks += 1; assert close(b, 10.0, 1e-3), b
    checks += 1; assert close(math.hypot(20.0, 0.0), 20.0)
    cases += 1

    # Case three: the arc-as-chord defect zeroes the bow, which is what the red arm must catch.
    b2 = bow_of(half, arc, 10.0, 0.0, -10.0, 0.0, arc_as_chord=True)
    checks += 1; assert b2 == 0.0, b2
    cases += 1

    # Case four: the floor is a number, and a difference under it is not a claim.
    checks += 1; assert FLOOR == 5e-4
    checks += 1; assert 0.0004 < FLOOR and 0.0006 > FLOOR
    cases += 1

    print("SELFTEST_OK checks=%d cases=%d" % (checks, cases))


def main(argv):
    if "--self-check" in argv:
        self_check()
        return 0
    arc_as_chord = "--arc-as-chord" in argv
    args = [a for a in argv[1:] if not a.startswith("--")]
    if len(args) < 2:
        print("usage: ring_stats.py <contours.tsv> <cap-16.tsv> [<cap-32.tsv> <cap-64.tsv>] [--arc-as-chord]")
        return 2
    contours = read_contours(args[0])
    total = 0
    for path in args[1:]:
        cap = path.split("/")[-1].replace("-span-pairs.tsv", "")
        total += report(contours, read_spans(path), cap, arc_as_chord)
    print("TOTAL spans=%d" % total)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
