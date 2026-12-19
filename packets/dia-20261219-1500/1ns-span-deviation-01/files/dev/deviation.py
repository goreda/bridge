#!/usr/bin/env python3
"""How far does each given span deviate from the captured contour it sits on?

Two inputs, both coordinates only: captured contour points and the span endpoint pairs a fitter
produced. Nothing here knows which spans were accepted, no threshold is read from anywhere, and
there is no verdict. The numbers are measurements; the decision is the reader's.

The rules are part of the result, so they are stated here and in TASK.md:
  - each span endpoint is attached to a contour point of its own contour: among the four nearest
    candidates on each side, take the pair with the smallest d1 + d2 whose arc is no longer than
    1.5 times the chord. Without that bound a thin stroke lets an endpoint attach to the other
    side, and the "deviation" becomes the width of the stroke instead of the bow of the arc;
  - the arc is the shorter of the two ways round the closed contour; a span whose two arcs are
    within 5 percent of the same length is counted as an ambiguous arc;
  - the deviation of an arc is the largest perpendicular distance from its interior points to the
    chord line. The two attached endpoints are not interior and are not counted;
  - a span whose two endpoints attach to the same contour point has no arc and is counted apart.

Standard library only: math, sys.
"""
import math
import sys

THRESHOLDS = (1.0, 2.0, 4.0)
NEAREST_K = 4
ARC_OVER_CHORD = 1.5
AMBIGUOUS_BAND = 0.05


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
        glyph, index, x1, y1, x2, y2 = line.rstrip('\n').split('\t')
        out.append((glyph, int(index), float(x1), float(y1), float(x2), float(y2)))
    return out


def nearest_k(points, x, y, k=NEAREST_K):
    ranked = sorted(((px - x) ** 2 + (py - y) ** 2, i) for i, (px, py) in enumerate(points))
    return [i for _d, i in ranked[:k]]


def arc_points(points, i, j):
    n = len(points)
    forward = [(i + k) % n for k in range((j - i) % n + 1)]
    backward = [(j + k) % n for k in range((i - j) % n + 1)]
    if len(forward) <= len(backward):
        return forward, backward
    return backward, forward


def arc_length(points, arc):
    total = 0.0
    for k in range(len(arc) - 1):
        a = points[arc[k]]
        b = points[arc[k + 1]]
        total += math.hypot(b[0] - a[0], b[1] - a[1])
    return total


def deviation(points, arc, ax, ay, bx, by, chord_only=False):
    dx, dy = bx - ax, by - ay
    length = math.hypot(dx, dy)
    if length < 1e-12:
        return None
    if chord_only:
        # The defect this card exists to expose: the arc replaced by the chord that stands in for it.
        return 0.0
    best = 0.0
    for idx in arc[1:-1]:
        px, py = points[idx]
        d = abs(dx * (ay - py) - (ax - px) * dy) / length
        if d > best:
            best = d
    return best


def quantile(values, q):
    if not values:
        return 0.0
    s = sorted(values)
    k = (len(s) - 1) * q
    lo, hi = int(math.floor(k)), int(math.ceil(k))
    if lo == hi:
        return s[lo]
    return s[lo] + (s[hi] - s[lo]) * (k - lo)


def measure(contours, spans, chord_only=False):
    rows = []
    degenerate = 0
    ambiguous = 0
    uncertain = 0
    moved = 0
    for (glyph, index, x1, y1, x2, y2) in spans:
        points = contours.get((glyph, index))
        if not points:
            uncertain += 1
            continue
        chord = math.hypot(x2 - x1, y2 - y1)
        if chord < 1e-9:
            degenerate += 1
            continue
        nearest_pair = (nearest_k(points, x1, y1)[0], nearest_k(points, x2, y2)[0])
        best = None
        for i in nearest_k(points, x1, y1):
            for j in nearest_k(points, x2, y2):
                if i == j:
                    continue
                arc, other = arc_points(points, i, j)
                length = arc_length(points, arc)
                if length > ARC_OVER_CHORD * chord:
                    continue
                score = (math.hypot(points[i][0] - x1, points[i][1] - y1)
                         + math.hypot(points[j][0] - x2, points[j][1] - y2))
                if best is None or score < best[0]:
                    best = (score, i, j, arc, other)
        if best is None:
            uncertain += 1
            continue
        _score, i, j, arc, other = best
        if (i, j) != nearest_pair:
            moved += 1
        if other and abs(len(arc) - len(other)) <= AMBIGUOUS_BAND * max(len(arc), len(other)):
            ambiguous += 1
        bow = deviation(points, arc, x1, y1, x2, y2, chord_only)
        if bow is None:
            degenerate += 1
            continue
        rows.append((glyph, index, len(arc), chord, bow))
    return rows, {"degenerate": degenerate, "ambiguous": ambiguous,
                  "uncertain": uncertain, "attachment_moved": moved}


def summarise(rows, counts):
    bows = [r[4] for r in rows]
    print("SPANS total=%d measurable=%d degenerate=%d ambiguous_arc=%d uncertain=%d attachment_moved=%d"
          % (len(rows) + counts["degenerate"] + counts["uncertain"], len(rows),
             counts["degenerate"], counts["ambiguous"], counts["uncertain"],
             counts["attachment_moved"]))
    print("BOW quantiles p50=%.4f p90=%.4f p99=%.4f max=%.4f mean=%.4f"
          % (quantile(bows, 0.5), quantile(bows, 0.9), quantile(bows, 0.99),
             max(bows) if bows else 0.0, sum(bows) / len(bows) if bows else 0.0))
    for t in THRESHOLDS:
        print("BOW above_%.1fpx=%d" % (t, sum(1 for b in bows if b > t)))
    for lo, hi in [(0, 8), (8, 16), (16, 32), (32, 64), (64, 128), (128, 1e9)]:
        sel = [r[4] for r in rows if lo <= r[3] < hi]
        label = "%d-%d" % (lo, hi) if hi < 1e8 else "%d+" % lo
        print("BY_LENGTH chord_%s spans=%d p50=%.4f p90=%.4f max=%.4f"
              % (label, len(sel), quantile(sel, 0.5), quantile(sel, 0.9),
                 max(sel) if sel else 0.0))
    per_glyph = {}
    for r in rows:
        per_glyph.setdefault(r[0], []).append(r[4])
    for glyph in sorted(per_glyph):
        v = per_glyph[glyph]
        print("BY_GLYPH glyph=%s spans=%d p50=%.4f p90=%.4f max=%.4f"
              % (glyph, len(v), quantile(v, 0.5), quantile(v, 0.9), max(v)))


def selfcheck(directory):
    """A square of side 40: a span along an edge bows 0, a span cutting the corner at 10 units
    from it bows 10/sqrt(2), which is 7.0710678."""
    contours = read_contours(directory + "/square-contour.tsv")
    spans = read_spans(directory + "/square-spans.tsv")
    rows, counts = measure(contours, spans)
    by_glyph = {}
    for r in rows:
        by_glyph.setdefault(r[0], []).append(r[4])
    failed = []
    if len(rows) != 2:
        failed.append("measurable=%d want 2" % len(rows))
    else:
        edge = by_glyph.get("edge", [])
        corner = by_glyph.get("corner", [])
        if not edge or edge[0] > 0.01:
            failed.append("edge bow=%s want 0" % edge)
        want = 10.0 / math.sqrt(2.0)
        if not corner or abs(corner[0] - want) > 0.01 * want:
            failed.append("corner bow=%s want %.4f" % (corner, want))
    mutated, _ = measure(contours, spans, chord_only=True)
    if any(r[4] != 0.0 for r in mutated):
        failed.append("the chord-only mutation still reports a bow")
    if failed:
        print("SELFTEST_FAILED %s" % "; ".join(failed))
        return 1
    print("SELFTEST_OK checks=%d cases=2" % 4)
    return 0


def main(argv):
    if len(argv) == 3 and argv[1] == "--self-check":
        return selfcheck(argv[2])
    if len(argv) == 3:
        rows, counts = measure(read_contours(argv[1]), read_spans(argv[2]))
        summarise(rows, counts)
        return 0
    if len(argv) == 5 and argv[1] == "--mutate":
        mode = argv[2]
        if mode != "chord-only":
            print("unknown mutation %s" % mode)
            return 2
        rows, _counts = measure(read_contours(argv[3]), read_spans(argv[4]), chord_only=True)
        print("MUTATION chord-only spans=%d all_bow_zero=%s"
              % (len(rows), all(r[4] == 0.0 for r in rows)))
        return 0
    print("usage: deviation.py <contours.tsv> <spans.tsv>")
    print("       deviation.py --self-check <fixture-dir>")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
