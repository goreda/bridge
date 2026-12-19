#!/usr/bin/env python3
"""Synthetic SRT/WebVTT conformance harness (1ns-harness-02).

Second corpus, same discipline as 1ns-harness-01: a fixture corpus, an expected-value
manifest in which every row carries the specification sentence its value comes from, and
a checker that re-derives each expected value from that sentence and asserts the manifest
agrees. Nothing here was recorded from any parser's behaviour.

What this corpus adds over the first: the two text formats rather than ASS, cue
identifiers and cue settings (which are not cue text), the two separators that are easy
to get wrong (SRT's comma and WebVTT's full stop), and the refusal cases where a format
is close but not the format.

    python3 check.py                 # verify the corpus against the specification
    python3 check.py --candidate X   # also compare a candidate's answers, row by row
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = os.path.join(HERE, "manifest.tsv")


# --- the specification rules the manifest cites -----------------------------------------

def blocks(body):
    """SRT and WebVTT: a cue is a block of consecutive lines separated from the next cue by
    one blank line. A file's blocks are its cues, plus any leading WEBVTT line."""
    return [b for b in re.split(r"\n[ \t]*\n", body.strip("\n")) if b.strip("\n")]


def block_at(body, ref):
    """The block a manifest row names as "block N" (1-based)."""
    m = re.fullmatch(r"block (\d+)", ref.strip())
    if not m:
        raise ValueError("not a block reference: %r" % ref)
    n = int(m.group(1))
    bs = blocks(body)
    if n < 1 or n > len(bs):
        raise ValueError("block %d does not exist (the fixture has %d)" % (n, len(bs)))
    return bs[n - 1]


def srt_timestamp(body, text):
    """SRT: "hh:mm:ss,mmm" - two hour digits, two minute digits, two second digits, a comma
    before the fraction, and exactly three millisecond digits."""
    m = re.fullmatch(r"(\d{2}):(\d{2}):(\d{2}),(\d{3})", text)
    if not m:
        raise ValueError("not an SRT timestamp: %r" % text)
    h, mi, s, ms = (int(g) for g in m.groups())
    return round(h * 3600 + mi * 60 + s + ms / 1000.0, 3)


def srt_timestamp_refused(body, text):
    """SRT: anything that is not exactly "hh:mm:ss,mmm" is refused. A full stop instead of
    the comma, or a one-digit hour, is not an SRT timestamp - the refusal is the expected
    answer for these rows (null), not a missing value."""
    try:
        srt_timestamp(body, text)
    except ValueError:
        return None
    raise ValueError("accepted, expected a refusal: %r" % text)


def vtt_timestamp(body, text):
    """WebVTT: "mm:ss.mmm" with an optional "hh:" in front - a full stop before the fraction,
    exactly three millisecond digits, and the hours group only when hours are non-zero."""
    m = re.fullmatch(r"(?:(\d{2}):)?(\d{2}):(\d{2})\.(\d{3})", text)
    if not m:
        raise ValueError("not a WebVTT timestamp: %r" % text)
    h, mi, s, ms = m.groups()
    h = int(h) if h else 0
    return round(h * 3600 + int(mi) * 60 + int(s) + int(ms) / 1000.0, 3)


def _vtt_cue(block):
    """WebVTT: a cue block's first line is a cue identifier when it is not itself a
    timestamp; the next line is the timestamp line, whose text after the timings is the cue
    settings; the lines after it are the cue text."""
    lines = block.split("\n")
    if not lines:
        raise ValueError("empty block")
    if "-->" in lines[0]:
        ident, ts_line, text_lines = "", lines[0], lines[1:]
    elif len(lines) >= 2 and "-->" in lines[1]:
        ident, ts_line, text_lines = lines[0], lines[1], lines[2:]
    else:
        raise ValueError("block is not a cue: %r" % lines[:2])
    timings, _, settings = ts_line.partition("-->")
    end_and_settings = settings.strip()
    parts = end_and_settings.split(None, 1)
    settings = parts[1].strip() if len(parts) > 1 else ""
    return ident, settings, text_lines


def vtt_block_identifier(body, ref):
    """WebVTT: a line before the timestamp line, when it is not itself a timestamp, is the
    cue identifier and is not cue text."""
    return _vtt_cue(block_at(body, ref))[0]


def vtt_block_settings(body, ref):
    """WebVTT: text after the timings on the timestamp line is cue settings, not cue text."""
    return _vtt_cue(block_at(body, ref))[1]


def srt_block_text(body, ref):
    """SRT: the lines after the timestamp line are the cue text, and a cue's text may run
    over several lines; the lines are kept in order and joined by a newline."""
    lines = block_at(body, ref).split("\n")
    if len(lines) < 2 or "-->" not in lines[1]:
        raise ValueError("block is not an SRT cue: %r" % lines[:2])
    return "\n".join(lines[2:])


RULES = {
    "srt_timestamp": srt_timestamp,
    "srt_timestamp_refused": srt_timestamp_refused,
    "vtt_timestamp": vtt_timestamp,
    "vtt_block_identifier": vtt_block_identifier,
    "vtt_block_settings": vtt_block_settings,
    "srt_block_text": srt_block_text,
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


def fixture_body(name):
    path = os.path.join(HERE, "fixtures", name)
    if not os.path.isfile(path):
        return None
    return open(path, encoding="utf-8").read()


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
        body = fixture_body(row["fixture"])
        if body is None:
            check("row %s: its fixture is readable" % row["id"], False, row["fixture"])
            continue
        try:
            derived = RULES[row["rule"]](body, row["input"])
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

    # 2. the fixtures the manifest names are present and carry what their rows point at:
    #    a literal input must appear in the fixture, a "block N" input must exist.
    fixtures = sorted({r["fixture"] for r in rows})
    for name in fixtures:
        body = fixture_body(name)
        check("fixture %s exists" % name, body is not None)
        if body is None:
            continue
        missing = []
        for r in rows:
            if r["fixture"] != name:
                continue
            if r["input"].startswith("block "):
                try:
                    block_at(body, r["input"])
                except ValueError:
                    missing.append(r["id"])
            elif r["input"] not in body:
                missing.append(r["id"])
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

    # 4. the count. A runner that measured fewer checks than the manifest names cannot pass.
    #    +1 is this check itself, so the printed n is the number the packet names.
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
