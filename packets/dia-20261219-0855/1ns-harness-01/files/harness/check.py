#!/usr/bin/env python3
"""Synthetic subtitle conformance harness (1ns-harness-01).

What this is: a fixture corpus plus an expected-value manifest in which every row
carries the specification sentence its value comes from, and a checker that
re-derives each expected value from that sentence and asserts the manifest agrees.

What this is not: a test of any product. The expected values are derived from the
format specifications below, not from the behaviour of any parser. A corpus
recorded from a parser's own answers can only prove that a parser agrees with
itself; a corpus derived from the specification can disagree with a parser, which
is the only thing that makes it a test.

    python3 check.py                 # verify the corpus against the specification
    python3 check.py --candidate X   # also compare a candidate's answers to the corpus
                                     # X is JSON: {"<row id>": <value or null>, ...}

Exit 0 and ALL_CHECKS_PASS n=<rows> only when the number of checks that ran equals
the number of manifest rows. A runner that measures fewer checks than the manifest
names cannot pass.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = os.path.join(HERE, "manifest.tsv")


# --- the specification rules the manifest cites -----------------------------------------
# Each function is one rule, written from the format specification, with the sentence it
# implements quoted above it. Nothing here reads a parser.

def ass_timestamp(text):
    """ASS: "h:mm:ss.cc" - one or more hour digits, minutes and seconds two digits, and a
    centisecond fraction of exactly two digits. Seconds value = h*3600 + m*60 + s + cc/100."""
    m = re.fullmatch(r"(\d+):(\d{2}):(\d{2})\.(\d{2})", text)
    if not m:
        raise ValueError("not an ASS timestamp: %r" % text)
    h, mi, s, cc = (int(g) for g in m.groups())
    return round(h * 3600 + mi * 60 + s + cc / 100.0, 2)


def srt_timestamp(text):
    """SRT: "hh:mm:ss,mmm" - a comma separates the fraction, and the fraction is
    milliseconds of exactly three digits."""
    m = re.fullmatch(r"(\d{2}):(\d{2}):(\d{2}),(\d{3})", text)
    if not m:
        raise ValueError("not an SRT timestamp: %r" % text)
    h, mi, s, ms = (int(g) for g in m.groups())
    return round(h * 3600 + mi * 60 + s + ms / 1000.0, 3)


def vtt_timestamp(text):
    """WebVTT: "mm:ss.mmm" (hours optional) - a full stop separates the fraction, and the
    fraction is milliseconds of exactly three digits."""
    m = re.fullmatch(r"(?:(\d{2}):)?(\d{2}):(\d{2})\.(\d{3})", text)
    if not m:
        raise ValueError("not a VTT timestamp: %r" % text)
    h, mi, s, ms = m.groups()
    h = int(h) if h else 0
    return round(h * 3600 + int(mi) * 60 + int(s) + int(ms) / 1000.0, 3)


def ass_colour(text):
    """ASS: "&H" followed by exactly 8 hex digits (AABBGGRR) or exactly 6 (BBGGRR, alpha 0),
    and the stored value is AARRGGBB - the two colour bytes are swapped."""
    if not text[:2].lower() == "&h":
        raise ValueError("no &H prefix: %r" % text)
    digits = text[2:]
    if len(digits) not in (6, 8) or not all(c in "0123456789abcdefABCDEF" for c in digits):
        raise ValueError("not 6 or 8 hex digits: %r" % text)
    v = int(digits, 16)
    aa = 0 if len(digits) == 6 else (v >> 24) & 0xFF
    bb = (v >> 16) & 0xFF
    gg = (v >> 8) & 0xFF
    rr = v & 0xFF
    return (aa << 24) | (rr << 16) | (gg << 8) | bb


def ass_text_field(text):
    """ASS Dialogue: with the five-field form (Layer, Start, End, Style, Text) the Text field
    is everything after the fourth comma, commas included, and is not split."""
    parts = text.split(",", 4)
    if len(parts) != 5:
        raise ValueError("not a five-field dialogue line: %r" % text)
    return parts[4]


def ass_colour_refused(text):
    """ASS: a colour field that is not "&H" plus exactly 6 or 8 hex digits is refused. A
    refusal is the expected answer for these rows - null, not a missing value."""
    try:
        ass_colour(text)
    except ValueError:
        return None
    raise ValueError("accepted, expected a refusal: %r" % text)


RULES = {
    "ass_timestamp": ass_timestamp,
    "srt_timestamp": srt_timestamp,
    "vtt_timestamp": vtt_timestamp,
    "ass_colour": ass_colour,
    "ass_text_field": ass_text_field,
    "ass_colour_refused": ass_colour_refused,
}


# --- the checker -------------------------------------------------------------------------

def load_manifest():
    rows = []
    with open(MANIFEST, encoding="utf-8") as fh:
        header = fh.readline().rstrip("\n").split("\t")
        want = ["id", "fixture", "rule", "input", "expected", "spec"]
        if header != want:
            raise SystemExit("manifest header is %r, expected %r" % (header, want))
        for line in fh:
            line = line.rstrip("\n")
            if not line:
                continue
            parts = line.split("\t")
            if len(parts) != len(want):
                raise SystemExit("manifest row has %d fields, expected %d: %r"
                                 % (len(parts), len(want), line))
            rows.append(dict(zip(want, parts)))
    return rows


def expected_value(row):
    rule = RULES[row["rule"]]
    raw = rule(row["input"])
    return raw


def compare(want, got):
    if isinstance(want, float):
        return isinstance(got, (int, float)) and abs(float(got) - want) < 1e-9
    return want == got


def main(argv):
    candidate = None
    if "--candidate" in argv:
        i = argv.index("--candidate")
        if i + 1 >= len(argv):
            raise SystemExit("--candidate needs a path")
        with open(argv[i + 1], encoding="utf-8") as fh:
            candidate = json.load(fh)

    rows = load_manifest()
    passed = failed = 0
    failures = []

    def check(name, ok, detail=""):
        nonlocal passed, failed
        if ok:
            passed += 1
            print("PASS %s" % name)
        else:
            failed += 1
            failures.append(name)
            print("FAIL %s %s" % (name, detail))

    # 1. every row is a claim whose value the cited specification sentence re-derives.
    for row in rows:
        try:
            derived = expected_value(row)
        except ValueError as exc:
            check("row %s: the cited rule derives a value" % row["id"], False, str(exc))
            continue
        try:
            declared = json.loads(row["expected"])
        except json.JSONDecodeError:
            check("row %s: the expected value is JSON" % row["id"], False, row["expected"])
            continue
        check("row %s: %s re-derives %s (%s)" % (row["id"], row["rule"], row["expected"], row["spec"]),
              compare(declared, derived), "derived %r" % (derived,))

    # 2. the fixtures the manifest names are present and carry the rows' inputs.
    fixtures = sorted({r["fixture"] for r in rows})
    for name in fixtures:
        path = os.path.join(HERE, "fixtures", name)
        body = open(path, encoding="utf-8").read() if os.path.isfile(path) else None
        check("fixture %s exists" % name, body is not None)
        if body is None:
            continue
        missing = [r["id"] for r in rows if r["fixture"] == name and r["input"] not in body]
        check("fixture %s carries every input its rows name" % name, not missing,
              "missing %r" % (missing,))

    # 3. an optional candidate's answers, compared row by row.
    if candidate is not None:
        for row in rows:
            if row["id"] not in candidate:
                check("candidate answers row %s" % row["id"], False, "no answer")
                continue
            want = json.loads(row["expected"])
            got = candidate[row["id"]]
            check("candidate matches row %s" % row["id"], compare(want, got),
                  "candidate %r, expected %r" % (got, want))

    # 4. the count. A runner that measured fewer checks than the manifest names cannot pass:
    # the corpus is the unit of work, and a green over a subset is a green over nothing.
    # +1 is this check itself: the count the runner prints includes it, so the number in the
    # packet and the number on stdout are the same number.
    expected_checks = len(rows) + len(fixtures) * 2 + (len(rows) if candidate is not None else 0) + 1
    check("the runner measured every check the manifest names (%d)" % expected_checks,
          passed + failed + 1 == expected_checks,
          "ran %d of %d" % (passed + failed + 1, expected_checks))

    print()
    if failed:
        print("CHECKS_FAILED n=%d" % failed)
        return 1
    print("ALL_CHECKS_PASS n=%d" % passed)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
