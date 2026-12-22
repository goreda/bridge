#!/usr/bin/env python3
"""Report where trace rectangles extend beyond their screens (top-left coordinates)."""

import argparse
import csv
from decimal import Decimal, localcontext
import re


RECT_FIELDS = ("x", "y", "w", "h")
GEOMETRY_FIELDS = tuple(f"{prefix}_{field}" for prefix in ("box", "screen") for field in RECT_FIELDS)
NUMBER = re.compile(r"[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)")


def read_rect(row, prefix):
    raw = [row[f"{prefix}_{field}"] for field in RECT_FIELDS]
    if any(value is None or len(value) > 32 or not NUMBER.fullmatch(value) for value in raw):
        raise ValueError(f"{prefix}: expected finite decimal coordinates (at most 32 characters)")
    x, y, width, height = map(Decimal, raw)
    if width < 0 or height < 0:
        raise ValueError(f"{prefix}: dimensions must be nonnegative")
    return x, y, width, height


def crossed_edges(box, screen):
    x, y, w, h = box
    sx, sy, sw, sh = screen
    # Coordinates are short fixed-point decimals. This precision keeps their
    # sums and differences exact even when scales differ; no contact tolerance.
    with localcontext() as context:
        context.prec = 80
        offsets = (
            ("left", sx - x),
            ("top", sy - y),
            ("right", x + w - (sx + sw)),
            ("bottom", y + h - (sy + sh)),
        )
    return [(edge, amount) for edge, amount in offsets if amount > 0]


def quantity(amount):
    plain = format(amount, "f")
    return plain.rstrip("0").rstrip(".") if "." in plain else plain


def render(transition, crossings):
    if not crossings:
        return f"INSIDE {transition}"
    details = " ".join(f"{edge}={quantity(amount)}" for edge, amount in crossings)
    return f"OUTSIDE {transition} {details}"


def report(stream):
    reader = csv.DictReader(stream, delimiter="\t", strict=True)
    headers = reader.fieldnames or []
    required = {"transition", *GEOMETRY_FIELDS}
    if len(headers) != len(set(headers)) or not required.issubset(headers):
        raise ValueError("expected a TSV header with transition and box/screen x, y, w, h fields")
    result = []
    for row in reader:
        try:
            name = row["transition"]
            if None in row or any(value is None for value in row.values()):
                raise ValueError("row width does not match header")
            if not name or not name.isprintable() or name != name.strip():
                raise ValueError("expected a printable, nonempty transition name")
            result.append(render(name, crossed_edges(read_rect(row, "box"), read_rect(row, "screen"))))
        except ValueError as exc:
            raise ValueError(f"line {reader.line_num}: {exc}") from exc
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", help="path to a TSV with box and screen rectangles")
    args = parser.parse_args()
    try:
        with open(args.trace, encoding="utf-8", newline="") as stream:
            lines = report(stream)
    except (OSError, ValueError, csv.Error) as exc:
        parser.exit(2, f"overlay-trace: {exc}\n")
    for line in lines:
        print(line)


if __name__ == "__main__":
    main()
