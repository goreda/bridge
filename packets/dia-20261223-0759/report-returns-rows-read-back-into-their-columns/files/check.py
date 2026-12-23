#!/usr/bin/env python3
"""The shape rule, executable over synthetic mini-rows.

The record itself is not in this packet: these rows are written to break one class each, so the classification the card asks a lab to
perform on real rows can be tested here. A row is read as cells between pipes; the header's count is the shape.
"""
CUTOFF = "2026-12-20"  # bridge 97ccdd90 put the state column in the header here; rows before it are counted apart
HEAD = 9
MINI = [
    ("widened", "| `a-card` | 1ns | 2026-12-20 | verdict `x | y` | pin | commit | push | reply | state |", 11, "widened"),
    ("short", "| `b-card` | 1ns | 2026-12-21 | verdict | pin | commit | push | reply |", 8, "short"),
    ("legacy", "| `c-card` | 1ns | 2026-12-19 | verdict | pin | commit | push | reply |", 8, "legacy"),
    ("honest", "| `d-card` | 1ns | 2026-12-22 | verdict | pin | commit | push | reply | state |", 9, "ok"),
    ("no-date", "| `e-card` | 1ns |  | verdict | pin | commit | push | reply |", 8, "short"),
]


def classify(line, head=HEAD):
    parts = line.split("|")
    cells = len(parts) - 2
    date = parts[3].strip() if len(parts) > 3 else ""
    if cells == head:
        return "ok"
    if date and date < CUTOFF:
        return "legacy"
    return "widened" if cells > head else "short"


def main():
    bad = 0
    for name, line, _counted, want in MINI:
        got = classify(line)
        print("%s %s %s" % (name, "PASS" if got == want else "FAIL", got))
        bad += 0 if got == want else 1
    print("MINI_ROWS read=%d fail=%d" % (len(MINI), bad))
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main())
