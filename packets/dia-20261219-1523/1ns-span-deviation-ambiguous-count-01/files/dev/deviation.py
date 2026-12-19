#!/usr/bin/env python3
"""How far does each fitted span deviate from the contour it sits on?

Two inputs, both coordinates only: captured contour points and the span endpoint pairs a fitter
produced. Nothing here knows which spans were accepted, no threshold is read from anywhere, and
there is no verdict. The numbers are measurements; the decision is the reader's.

Two rules are part of the result, so they are stated here and in TASK.md.

Attachment (measure mode):
  - each span endpoint is attached to a contour point of its own contour: among the four nearest
    candidates on each side, take the pair with the smallest d1 + d2 whose arc is no longer than
    1.5 times the chord. Without that bound a thin stroke lets an endpoint attach to the other
    side, and the "deviation" becomes the width of the stroke instead of the bow of the arc;
  - the arc is the shorter of the two ways round the closed contour;
  - one criterion decides an ambiguous arc, and it is physical length: the two arcs are ambiguous
    when their lengths are within 5 percent of the longer one. Sample counts are not a measure of
    an arc, so no point-count test is used anywhere;
  - the deviation of an arc is the largest perpendicular distance from its interior points to the
    chord line. The two attached endpoints are not interior and are not counted;
  - a span whose two endpoints attach to the same contour point has no arc and is counted apart.

Span derivation (derive mode), used to produce the span pairs this card measures:
  - a contour point is a corner when the direction turns by 60 degrees or more between the point
    three samples before it and the point three samples after it, and it is the local maximum of
    that turn within those six samples; a contour with fewer than two corners is split at the two
    points farthest apart;
  - the split points cut the closed contour into arcs;
  - an arc is cut at its arc-length midpoint, and each half is cut again, until the piece is at
    most 32 units of physical length and its arc is at most 1.45 times its own chord. The second
    bound keeps every span inside the attachment rule below, which refuses an arc longer than 1.5
    times its chord, so a span this card measures is never a span this card cannot measure;
  - the rule uses corner geometry, arc length and chord length only. No distance to a chord is
    read here, so a span cannot be shaped by the deviation it is later measured for.

Standard library only: math, sys.
"""
import math
import sys

THRESHOLDS = (1.0, 2.0, 4.0)
NEAREST_K = 4
ARC_OVER_CHORD = 1.5
AMBIGUOUS_BAND = 0.05
CORNER_DEGREES = 60.0
CORNER_HALFWINDOW = 3
MAX_SPAN_ARC = 32.0
MAX_ARC_OVER_CHORD = 1.45


def read_contours(path):
    data = {}
    for line in open(path, encoding='utf-8'):
        if line.startswith('#') or not line.strip():
            continue
        glyph, index, x, y = line.rstrip('\n').split('\t')
        data.setdefault((glyph, int(index)), []).append((float(x), float(y)))
    return data


def read_spans(path):
    """Span rows: glyph, contour, x1, y1, x2, y2 and, optionally, xm, ym.

    The last two are the arc's sample range: the index the arc starts at and the index it ends at, taken
    in the order the contour is walked. A pair of points on a closed contour has two arcs; without a side
    a span can only mean the shorter one, and the longer half of a symmetric contour cannot be named at
    all. An index range names one arc exactly, so two arcs of equal length are still two spans, and no
    tie has to be broken anywhere.
    """
    out = []
    for line in open(path, encoding='utf-8'):
        if line.startswith('#') or not line.strip():
            continue
        cols = line.rstrip('\n').split('\t')
        if len(cols) == 6:
            glyph, index, x1, y1, x2, y2 = cols
            out.append((glyph, int(index), float(x1), float(y1), float(x2), float(y2), None))
        elif len(cols) == 8:
            glyph, index, x1, y1, x2, y2, i0, i1 = cols
            out.append((glyph, int(index), float(x1), float(y1), float(x2), float(y2),
                        (int(i0), int(i1))))
        else:
            raise SystemExit("span row with %d columns: %s" % (len(cols), line.rstrip()))
    return out


def nearest_k(points, x, y, k=NEAREST_K):
    ranked = sorted(((px - x) ** 2 + (py - y) ** 2, i) for i, (px, py) in enumerate(points))
    return [i for _d, i in ranked[:k]]


def arc_points(points, i, j):
    """The two ways round the closed contour, shorter first.

    The shorter way is decided by physical arc length. Sample count is not a length: uneven sampling
    makes a short arc with many samples look longer than a long arc with few, and choosing by count
    picks the wrong way round on exactly the contours where the two ways are close.
    """
    n = len(points)
    forward = [(i + k) % n for k in range((j - i) % n + 1)]
    backward = [(j + k) % n for k in range((i - j) % n + 1)]
    if arc_length(points, forward) <= arc_length(points, backward):
        return forward, backward
    return backward, forward


def arc_points_by_count(points, i, j):
    """The way the shipped tool chose the arc before this card: by sample count.

    Kept so the arm can show what it does. It is not used by any derivation or measurement path.
    """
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


def turn_degrees(points, i, half=CORNER_HALFWINDOW):
    n = len(points)
    a = points[(i - half) % n]
    b = points[i]
    c = points[(i + half) % n]
    v1 = (b[0] - a[0], b[1] - a[1])
    v2 = (c[0] - b[0], c[1] - b[1])
    l1 = math.hypot(*v1)
    l2 = math.hypot(*v2)
    if l1 < 1e-12 or l2 < 1e-12:
        return 0.0
    cos = (v1[0] * v2[0] + v1[1] * v2[1]) / (l1 * l2)
    cos = max(-1.0, min(1.0, cos))
    return math.degrees(math.acos(cos))


def corners(points):
    n = len(points)
    if n < 2 * CORNER_HALFWINDOW + 2:
        return []
    turns = [turn_degrees(points, i) for i in range(n)]
    found = []
    for i in range(n):
        if turns[i] < CORNER_DEGREES:
            continue
        window = [turns[(i + k) % n] for k in range(-CORNER_HALFWINDOW, CORNER_HALFWINDOW + 1)]
        if turns[i] < max(window):
            continue
        if found and min((i - found[-1]) % n, (found[-1] - i) % n) <= CORNER_HALFWINDOW:
            continue
        found.append(i)
    return found


def diameter_pair(points):
    best = (-1.0, 0, 0)
    n = len(points)
    for i in range(0, n, max(1, n // 120)):
        for j in range(i + 1, n, max(1, n // 120)):
            d = (points[i][0] - points[j][0]) ** 2 + (points[i][1] - points[j][1]) ** 2
            if d > best[0]:
                best = (d, i, j)
    return best[1], best[2]


def split_points(points):
    found = corners(points)
    if len(found) < 2:
        a, b = diameter_pair(points)
        return [a, b], len(found)
    return found, len(found)


def _split_arc(points, arc, out, max_arc, max_ratio, depth=0):
    """Cut one arc until every piece is short enough and curved little enough to be measurable."""
    if len(arc) < 4:
        out.append((arc[0], arc[-1], arc[len(arc) // 2]))
        return
    length = arc_length(points, arc)
    a = points[arc[0]]
    b = points[arc[-1]]
    chord = math.hypot(b[0] - a[0], b[1] - a[1])
    short = length <= max_arc
    flat = chord > 1e-12 and length <= max_ratio * chord
    if short and flat:
        out.append((arc[0], arc[-1], arc[len(arc) // 2]))
        return
    if depth > 12:
        out.append((arc[0], arc[-1], arc[len(arc) // 2]))
        return
    half = length / 2.0
    walked = 0.0
    cut = len(arc) // 2
    for k in range(len(arc) - 1):
        seg = math.hypot(points[arc[k + 1]][0] - points[arc[k]][0],
                         points[arc[k + 1]][1] - points[arc[k]][1])
        if walked + seg >= half:
            cut = k + 1
            break
        walked += seg
    cut = max(1, min(len(arc) - 2, cut))
    _split_arc(points, arc[:cut + 1], out, max_arc, max_ratio, depth + 1)
    _split_arc(points, arc[cut:], out, max_arc, max_ratio, depth + 1)


def _mid(points, i, j):
    """The sample index at the middle of the arc from i to j, which names the side."""
    arc, _other = arc_points(points, i, j)
    return arc[len(arc) // 2]


def derive_contour(points, max_arc=MAX_SPAN_ARC, max_ratio=MAX_ARC_OVER_CHORD, legacy=False):
    """Split one closed contour into spans. Returns (list of (i, j), corner count, max arc)."""
    splits, ncorner = split_points(points)
    splits = sorted(set(splits))
    spans = []
    for k in range(len(splits)):
        i = splits[k]
        j = splits[(k + 1) % len(splits)]
        if i == j:
            continue
        # The arc between two consecutive split points is the one that follows the contour from the
        # first to the second. It is not chosen by length: with two split points the two ways round
        # are equal, a length test breaks the tie on float noise, and both halves of the contour can
        # then resolve to the same arc. That is how a derivation loses half a contour and repeats the
        # spans it kept.
        if legacy:
            arc, _other = arc_points_by_count(points, i, j)
        else:
            n = len(points)
            arc = [(i + m) % n for m in range((j - i) % n + 1)]
        _split_arc(points, arc, spans, max_arc, max_ratio)
    # A pair is a set of two contour points: the same two points, whichever way round, are one span.
    seen = set()
    unique = []
    for (i, j, _mid) in spans:
        key = (i, j)
        if key in seen:
            continue
        seen.add(key)
        unique.append((i, j))
    n = len(points)
    # The length reported for a span is the length of the arc the span names, in the order it walks the
    # contour. Reporting the shorter way round instead would show a cap that is not the cap in force.
    arcs = [arc_length(points, [(a + k) % n for k in range((b - a) % n + 1)]) for a, b in unique]
    over = sum(1 for L in arcs if L > max_arc + 1e-9)
    return unique, ncorner, (max(arcs) if arcs else 0.0), len(spans) - len(unique), over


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
    duplicates = 0
    seen = set()
    for (glyph, index, x1, y1, x2, y2, side) in spans:
        points = contours.get((glyph, index))
        if not points:
            uncertain += 1
            continue
        chord = math.hypot(x2 - x1, y2 - y1)
        if chord < 1e-9:
            degenerate += 1
            continue
        if side is not None:
            i0, i1 = side
            n = len(points)
            if not (0 <= i0 < n and 0 <= i1 < n) or i0 == i1:
                uncertain += 1
                continue
            arc = [(i0 + k) % n for k in range((i1 - i0) % n + 1)]
            # The criterion is evaluated for every span, including one whose arc is named by a range:
            # the two ways round still exist, and their lengths are what the rule is about.
            other = [(i1 + k) % n for k in range((i0 - i1) % n + 1)]
            la = arc_length(points, arc)
            lb = arc_length(points, other)
            key = (glyph, index, i0, i1)
            if key in seen:
                duplicates += 1
                continue
            seen.add(key)
            # Counted after the duplicate check: the number reported is distinct spans, not rows.
            if other and abs(la - lb) <= AMBIGUOUS_BAND * max(la, lb):
                ambiguous += 1
            bow = deviation(points, arc, points[i0][0], points[i0][1], points[i1][0], points[i1][1],
                            chord_only)
            if bow is None:
                degenerate += 1
                continue
            rows.append((glyph, index, len(arc),
                         math.hypot(points[i1][0] - points[i0][0], points[i1][1] - points[i0][1]), bow))
            continue
        nearest_pair = (nearest_k(points, x1, y1)[0], nearest_k(points, x2, y2)[0])
        best = None
        for i in nearest_k(points, x1, y1):
            for j in nearest_k(points, x2, y2):
                if i == j:
                    continue
                arc, other = arc_points(points, i, j)
                if side is not None:
                    # The row names its side: take the arc whose midpoint sits nearer the named point,
                    # whichever of the two is longer.
                    mid_a = points[arc[len(arc) // 2]]
                    mid_b = points[other[len(other) // 2]] if other else mid_a
                    da = math.hypot(mid_a[0] - side[0], mid_a[1] - side[1])
                    db = math.hypot(mid_b[0] - side[0], mid_b[1] - side[1])
                    if db < da:
                        arc, other = other, arc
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
        key = (glyph, index, min(i, j), max(i, j), arc[len(arc) // 2])
        if key in seen:
            duplicates += 1
            continue
        seen.add(key)
        if (i, j) != nearest_pair:
            moved += 1
        if other:
            la = arc_length(points, arc)
            lb = arc_length(points, other)
            if abs(la - lb) <= AMBIGUOUS_BAND * max(la, lb):
                ambiguous += 1
        bow = deviation(points, arc, x1, y1, x2, y2, chord_only)
        if bow is None:
            degenerate += 1
            continue
        rows.append((glyph, index, len(arc), chord, bow))
    return rows, {"degenerate": degenerate, "ambiguous": ambiguous,
                  "uncertain": uncertain, "attachment_moved": moved, "duplicates": duplicates}


def summarise(rows, counts):
    bows = [r[4] for r in rows]
    print("SPANS total=%d measurable=%d degenerate=%d ambiguous_arc=%d uncertain=%d attachment_moved=%d"
          % (len(rows) + counts["degenerate"] + counts["uncertain"], len(rows),
             counts["degenerate"], counts["ambiguous"], counts["uncertain"],
             counts["attachment_moved"]))
    print("DUPLICATES pairs=%d unique=%d rule=the_same_two_endpoints_and_the_same_side"
          % (counts["duplicates"], len(rows)))
    print("AMBIGUOUS rule=physical_arc_length_within_%.0f_percent_of_the_longer"
          % (AMBIGUOUS_BAND * 100))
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


def derive(contours, stream, max_arc=MAX_SPAN_ARC, max_ratio=MAX_ARC_OVER_CHORD, legacy=False):
    stream.write("# glyph\tcontour\tx1\ty1\tx2\ty2\ti0\ti1  (i0,i1 is the arc's sample range: it names the side)\n")
    total = 0
    duplicates_total = 0
    over_total = 0
    for (glyph, index) in sorted(contours):
        points = contours[(glyph, index)]
        spans, ncorner, maxarc, dropped, over = derive_contour(points, max_arc, max_ratio, legacy)
        over_total += over
        duplicates_total += dropped
        for i, j in spans:
            ax, ay = points[i]
            bx, by = points[j]
            stream.write("%s\t%d\t%.4f\t%.4f\t%.4f\t%.4f\t%d\t%d\n"
                         % (glyph, index, ax, ay, bx, by, i, j))
        total += len(spans)
        # The span pairs go to stdout as TSV; the summary goes to stderr so the two never mix.
        sys.stderr.write("DERIVE glyph=%s contour=%d points=%d corners=%d spans=%d duplicates=%d max_arc=%.4f\n"
                         % (glyph, index, len(points), ncorner, len(spans), dropped, maxarc))
    sys.stderr.write("DERIVE caps max_arc=%.2f max_ratio=%.2f total_spans=%d duplicates_total=%d "
                     "spans_over_cap=%d\n"
                     % (max_arc, max_ratio, total, duplicates_total, over_total))


def contour_audit(contours, max_step, stream):
    """Check a contour file for what the measurement needs: uniform sampling and a sampled closure.

    A contour whose closing segment is not sampled ends in one long jump from its last point back to its
    first. That jump has two points, so no cap can cut it, and every distribution measured on it carries a
    span that is not a measurement of the curve. The audit names the numbers instead of trusting the file.
    """
    total_points = 0
    worst_step = 0.0
    worst_closing = 0.0
    over = 0
    for (glyph, index) in sorted(contours):
        points = contours[(glyph, index)]
        n = len(points)
        total_points += n
        steps = [math.hypot(points[(k + 1) % n][0] - points[k][0], points[(k + 1) % n][1] - points[k][1])
                 for k in range(n)]
        closing = math.hypot(points[0][0] - points[-1][0], points[0][1] - points[-1][1])
        worst_step = max(worst_step, max(steps) if steps else 0.0)
        worst_closing = max(worst_closing, closing)
        bad = closing > max_step or max(steps) > max_step
        if bad:
            over += 1
        stream.write("CONTOUR_AUDIT glyph=%s contour=%d points=%d max_step=%.4f closing_step=%.4f %s\n"
                     % (glyph, index, n, max(steps) if steps else 0.0, closing,
                        "OVER" if bad else "ok"))
    stream.write("CONTOUR_AUDIT total_contours=%d total_points=%d max_step=%.4f max_closing=%.4f "
                 "limit=%.4f over=%d\n"
                 % (len(contours), total_points, worst_step, worst_closing, max_step, over))
    return 0 if over == 0 else 1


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
    # Derivation: the square's four corners give four arcs of 40, each cut in two by the 32-unit
    # cap, so eight spans of 20, every one of them bowing nothing.
    sq = read_contours(directory + "/square-contour.tsv")
    for (glyph, index) in sq:
        spans_d, ncorner, maxarc, _d, _o = derive_contour(sq[(glyph, index)])
        if ncorner != 4:
            failed.append("derive square corners=%d want 4" % ncorner)
        if len(spans_d) != 8:
            failed.append("derive square spans=%d want 8" % len(spans_d))
        if abs(maxarc - 20.0) > 0.05:
            failed.append("derive square max_arc=%.4f want 20" % maxarc)
        rows_d, _c = measure(sq, [(glyph, index, sq[(glyph, index)][i][0], sq[(glyph, index)][i][1],
                                   sq[(glyph, index)][j][0], sq[(glyph, index)][j][1],
                                   (i, j))
                                  for i, j in spans_d])
        if any(r[4] > 0.01 for r in rows_d):
            failed.append("derive square bows=%s want all 0" % [r[4] for r in rows_d])
    # Derivation without a corner: a circle of radius 10 has no corner, is split at its diameter,
    # and each half is cut again by the curvature bound, so four quarter arcs. A quarter arc of
    # radius 10 bows 10 * (1 - cos 45) = 2.9289, within 5 percent because the cut lands on the
    # nearest sample and the quarter is therefore not exactly 90 degrees.
    ci = read_contours(directory + "/circle-contour.tsv")
    for (glyph, index) in ci:
        pts = ci[(glyph, index)]
        spans_d, ncorner, maxarc, _d, _o = derive_contour(pts)
        if ncorner != 0:
            failed.append("derive circle corners=%d want 0" % ncorner)
        if len(spans_d) != 4:
            failed.append("derive circle spans=%d want 4" % len(spans_d))
        rows_d, _c = measure(ci, [(glyph, index, pts[i][0], pts[i][1], pts[j][0], pts[j][1],
                                   (i, j))
                                  for i, j in spans_d])
        worst = max((r[4] for r in rows_d), default=0.0)
        want_circle = 10.0 * (1.0 - math.cos(math.pi / 4.0))
        if abs(worst - want_circle) > 0.05 * want_circle:
            failed.append("derive circle bow=%.4f want %.4f" % (worst, want_circle))
    if failed:
        print("SELFTEST_FAILED %s" % "; ".join(failed))
        return 1
    print("SELFTEST_OK checks=8 cases=3")
    return 0


def main(argv):
    if len(argv) == 3 and argv[1] == "--self-check":
        return selfcheck(argv[2])
    if len(argv) >= 3 and argv[1] == "--contour-audit":
        max_step = 1.0
        if len(argv) == 5 and argv[3] == "--max-step":
            max_step = float(argv[4])
        return contour_audit(read_contours(argv[2]), max_step, sys.stdout)
    if len(argv) >= 3 and argv[1] == "--derive":
        max_arc = MAX_SPAN_ARC
        max_ratio = MAX_ARC_OVER_CHORD
        rest = argv[3:]
        legacy = False
        if rest and rest[0] == "--legacy-select":
            legacy = True
            rest = rest[1:]
        if rest:
            if len(rest) != 3 or rest[0] != "--caps":
                print("usage: deviation.py --derive <contours.tsv> [--caps <max_arc> <max_ratio>] [--legacy-select]")
                return 2
            max_arc = float(rest[1])
            max_ratio = float(rest[2])
        derive(read_contours(argv[2]), sys.stdout, max_arc, max_ratio, legacy)
        return 0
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
    print("       deviation.py --derive <contours.tsv>")
    print("       deviation.py --contour-audit <contours.tsv> [--max-step <units>]")
    print("       deviation.py --self-check <fixture-dir>")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
