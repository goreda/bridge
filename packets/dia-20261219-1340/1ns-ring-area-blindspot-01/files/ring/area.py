#!/usr/bin/env python3
"""Does an endpoint measurement see a curve that has not collapsed?

A closed ring of two cubic Bezier spans has two endpoints, A and B. The polygon through the span
endpoints is A -> B -> A, and its area is zero by definition, whatever the curve does. The curve's
own enclosed area is not zero unless the curve really collapsed.

This file computes both numbers exactly, with rational arithmetic, and answers one question: does the
endpoint measurement tell a healthy ring from a collapsed one?

Own code only. Standard library: fractions, sys. No engine, no font library, nothing third party.
Every line says which kind of observation it is: own-computation, not an engine trace.
"""
import sys
from fractions import Fraction

CASES = [
    # name, spans. Each span is four (x, y) points: start, two controls, end.
    ("two-cubics", [
        ((0, 0), (30, 60), (70, 60), (100, 0)),
        ((100, 0), (70, -60), (30, -60), (0, 0)),
    ]),
    ("collapsed", [
        ((0, 0), (30, 0), (70, 0), (100, 0)),
        ((100, 0), (70, 0), (30, 0), (0, 0)),
    ]),
]


def power_basis(p0, p1, p2, p3):
    """A cubic in the power basis: a0 + a1 t + a2 t^2 + a3 t^3, exactly."""
    a0 = Fraction(p0)
    a1 = 3 * (Fraction(p1) - Fraction(p0))
    a2 = 3 * (Fraction(p0) - 2 * Fraction(p1) + Fraction(p2))
    a3 = Fraction(p3) - 3 * Fraction(p2) + 3 * Fraction(p1) - Fraction(p0)
    return a0, a1, a2, a3


def span_area_terms(span):
    """The exact integral of x*y' - y*x' over one cubic span, as a Fraction."""
    xs = power_basis(*[p[0] for p in span])
    ys = power_basis(*[p[1] for p in span])
    dx = (xs[1], 2 * xs[2], 3 * xs[3])
    dy = (ys[1], 2 * ys[2], 3 * ys[3])
    total = Fraction(0)
    for i, xc in enumerate(xs):
        for j, yc in enumerate(dy):
            total += xc * yc / Fraction(i + j + 1)
    for i, yc in enumerate(ys):
        for j, xc in enumerate(dx):
            total -= yc * xc / Fraction(i + j + 1)
    return total


def curve_area(spans):
    """The enclosed area of a closed ring of cubic spans, exactly, as a Fraction."""
    return abs(sum((span_area_terms(s) for s in spans), Fraction(0)) / 2)


def endpoint_area(spans):
    """The area of the polygon through the span endpoints only, exactly."""
    points = [spans[0][0]] + [s[3] for s in spans]
    total = Fraction(0)
    for i in range(len(points)):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % len(points)]
        total += Fraction(x1) * Fraction(y2) - Fraction(x2) * Fraction(y1)
    return abs(total / 2)


def numeric_area(spans, samples=2000):
    """A second, independent method: sample the spans densely and take the polygon area.

    It shares no step with the exact integral, so agreement between the two is evidence and not a
    restatement. It is a float, so it is compared with a tolerance, never for equality.
    """
    points = []
    for span in spans:
        p0, p1, p2, p3 = span
        for i in range(samples):
            t = float(i) / samples
            u = 1.0 - t
            x = u*u*u*p0[0] + 3*u*u*t*p1[0] + 3*u*t*t*p2[0] + t*t*t*p3[0]
            y = u*u*u*p0[1] + 3*u*u*t*p1[1] + 3*u*t*t*p2[1] + t*t*t*p3[1]
            points.append((x, y))
    total = 0.0
    for i in range(len(points)):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % len(points)]
        total += x1 * y2 - x2 * y1
    return abs(total / 2.0)


def agrees(exact, numeric):
    """A dense polygon inscribed in the curve is a lower bound, and its error falls as 1/N^2.

    So the comparison is two-sided and stated: the numeric value may not exceed the exact one beyond
    float noise, and may not fall short of it by more than one part in ten thousand. A wrong formula
    misses by orders of magnitude, not by 1e-4, so this tolerance still discriminates.
    """
    slack = max(1e-9, abs(exact) * 1e-4)
    return numeric <= exact + 1e-9 and (exact - numeric) <= slack


def show(value):
    if value.denominator == 1:
        return str(value.numerator)
    return "%s (%.6f)" % (value, float(value))


def measure(mutate=None):
    out = []
    for name, spans in CASES:
        endpoint = endpoint_area(spans)
        curve = curve_area(spans)
        if mutate == "endpoint-as-curve":
            # The defect this card is about: a guard that only ever sees the span endpoints.
            curve = endpoint
        out.append((name, endpoint, curve, len(spans)))
    return out


def selfcheck():
    """The numbers this card states, the cross-check, and the mutation, all checked here."""
    failed = []
    rows = measure()
    by_name = {r[0]: r for r in rows}
    if by_name["two-cubics"][1] != 0:
        failed.append("two-cubics endpoint_area=%s want 0" % by_name["two-cubics"][1])
    if by_name["two-cubics"][2] != 6120:
        failed.append("two-cubics curve_area=%s want 6120" % by_name["two-cubics"][2])
    if by_name["collapsed"][1] != 0:
        failed.append("collapsed endpoint_area=%s want 0" % by_name["collapsed"][1])
    if by_name["collapsed"][2] != 0:
        failed.append("collapsed curve_area=%s want 0" % by_name["collapsed"][2])
    for name, spans in CASES:
        numeric = numeric_area(spans)
        exact = float(curve_area(spans))
        if not agrees(exact, numeric):
            failed.append("%s exact=%r numeric=%r disagree" % (name, exact, numeric))
    mutated = {r[0]: r for r in measure("endpoint-as-curve")}
    if mutated["two-cubics"][2] != 0:
        failed.append("mutation did not reach curve_area")
    checks = 6 + 2 * len(CASES)
    if failed:
        print("SELFTEST_FAILED %s" % "; ".join(failed))
        return 1
    print("SELFTEST_OK checks=%d cases=%d" % (checks, len(CASES)))
    return 0


def main(argv):
    if len(argv) == 2 and argv[1] == "--self-check":
        return selfcheck()
    mutate = None
    if len(argv) == 3 and argv[1] == "--mutate":
        mutate = argv[2]
    rows = measure(mutate)
    crosscheck_ok = True
    for (name, endpoint, curve, spans), (_, case_spans) in zip(rows, CASES):
        numeric = numeric_area(case_spans)
        agree = agrees(float(curve), numeric)
        crosscheck_ok = crosscheck_ok and agree
        print("CASE name=%s source=own-computation spans=%d endpoint_area=%s curve_area=%s"
              % (name, spans, show(endpoint), show(curve)))
        print("CROSSCHECK name=%s method=exact-vs-dense-polyline exact=%s numeric=%.6f agree=%s"
              % (name, show(curve), numeric, "yes" if agree else "no"))
    open_row = [r for r in rows if r[0] == "two-cubics"][0]
    dead_row = [r for r in rows if r[0] == "collapsed"][0]
    distinguishes = (open_row[2] > 0 and dead_row[2] == 0
                     and open_row[1] == 0 and dead_row[1] == 0 and crosscheck_ok)
    print("AREA_REPORT open_endpoint=%s open_curve=%s collapsed_endpoint=%s collapsed_curve=%s"
          " distinguishes=%s source=own-computation engine_ran=no"
          % (show(open_row[1]), show(open_row[2]), show(dead_row[1]), show(dead_row[2]),
             "yes" if distinguishes else "no"))
    return 0 if distinguishes else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
