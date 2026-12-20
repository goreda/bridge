#!/usr/bin/env python3
"""gorav decode line wiring: the M1a record PLAN v6-3 names, and the only place it may print.

STATE.md (2026-12-15) recorded GorAVLogLines.decodeLine as written and not wired: the formatter
existed in GorAVCore and nothing in the delivery tree called it. This test is the call site's
witness. It fails when the record is missing, when it is emitted outside the open path, when the
formatter is called from anywhere but the one mapping helper, and when the line claims a hardware
decode the session never published.

Run: python3 Tests/Structure/gorav_decode_line_wiring_test.py [--file <path to Gorav.swift>]
Exit 0 green, 1 red with one named reason. Linux, no Swift toolchain, no network.
"""
import argparse
import pathlib
import re
import sys

HOST = pathlib.Path("archive/gor/Sources/gor/Playback/Gorav.swift")
FORMATTER = "GorAVLogLines.decodeLine("
HELPER_DEF = re.compile(r"static func decodeLine\(_ reading: PlaybackStateReading\) -> String \{")
CALL_IN_OPEN = "Self.decodeLine(reading)"
REASONS_OK = {None, "hwdec-unavailable", "hwdec-wrong-shape", "hwdec-empty-name"}


def fail(reason, detail=""):
    print("FAIL gorav-decode-line-wiring: %s%s" % (reason, (" " + detail) if detail else ""))
    sys.exit(1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--file", default=None, help="Gorav.swift to check (default: the delivery tree)")
    args = ap.parse_args()
    path = pathlib.Path(args.file) if args.file else HOST
    if not path.exists():
        # tolerate being run from the repository root
        alt = pathlib.Path(__file__).resolve().parents[4] / HOST
        if alt.exists():
            path = alt
        else:
            fail("source-missing", str(path))
    text = path.read_text(encoding="utf-8")

    # 1. the formatter is called at all
    if FORMATTER not in text:
        fail("call-site-missing", "no %s in %s" % (FORMATTER, path.name))

    # 2. every formatter call sits inside the one mapping helper
    m = HELPER_DEF.search(text)
    if not m:
        fail("helper-missing", "no decodeLine(_ reading: PlaybackStateReading) helper")
    start = m.start()
    depth, i = 0, text.index("{", start)
    end = None
    while i < len(text):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                end = i + 1
                break
        i += 1
    if end is None:
        fail("helper-unterminated")
    helper = text[start:end]
    calls = [c.start() for c in re.finditer(re.escape(FORMATTER), text)]
    outside = [c for c in calls if not (start <= c < end)]
    if outside:
        fail("formatter-called-outside-helper", "%d call(s)" % len(outside))

    # 3. the helper is called inside the open path, once
    opened = text.find("case .opened:")
    first_frame = text.find("case .firstFrame:")
    if opened < 0 or first_frame < 0 or first_frame < opened:
        fail("open-path-not-found")
    open_slice = text[opened:first_frame]
    if open_slice.count(CALL_IN_OPEN) != 1:
        fail("open-call-count", "expected 1 %s, found %d" % (CALL_IN_OPEN, open_slice.count(CALL_IN_OPEN)))

    # 4. zero-copy=yes is reachable only from the named-decoder arm
    yes = [c.start() for c in re.finditer(r"decodeLine\(zeroCopy: true", text)]
    if len(yes) != 1:
        fail("zero-copy-yes-count", "expected exactly 1, found %d" % len(yes))
    arm_start = text.rfind("case .success(", start, yes[0])
    arm = text[arm_start:yes[0]] if arm_start >= 0 else ""
    if ".decoder(" not in arm:
        fail("zero-copy-yes-without-decoder", "the yes arm does not read .decoder")

    # 5. reason tokens are the fixed set or nil
    for reason in re.findall(r"reason: (nil|\"[^\"]*\")", helper):
        token = None if reason == "nil" else reason.strip('"')
        if token not in REASONS_OK:
            fail("unknown-reason-token", token)

    print("PASS gorav-decode-line-wiring: formatter=%d helper=%d open-call=%d zero-copy-yes=1 reasons=%d"
          % (len(calls), 1, open_slice.count(CALL_IN_OPEN), len(REASONS_OK) - 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
