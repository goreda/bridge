#!/usr/bin/env python3
"""check-harness-truth.py - BB2/contain7 gate: a test may not judge product code by reading or compiling it.

The rule (block 2487, BB2a, and the night entry's section 4): product code is exercised only
through the product target (@testable import gor, or the built binary's own log). No test may
read a product source file, slice it by a marker, or compile a slice of it. Two red builds
reached the owner tonight because a harness reported PASS on behaviour it never ran: both
containment probes sliced `enum TrackedUIContainment` out of the source and compiled it at file
scope, which is the construction the product itself rejects.

Classification is per file, not per line, and it demands evidence of use, not a mention:

  R2 SOURCE_READ    the file names a product source (Sources/gor/**/*.swift) AND uses a read
                    primitive (read_text, open(, Path(, cat, subprocess). A comment that names
                    a path is not a read.
  R3 MARKER_SLICE   an R2 file cuts that text: .index(, sed -n, cut -d, head -n, a[start:stop].
  R1 SLICED_COMPILE the file invokes a compiler on named files: swiftc/swift-frontend/xcrun
                    swiftc on a line that also names a .swift file, -o or -typecheck. A line
                    that only mentions the word (a NOT_RUN message, a "not in line" test) is
                    counted as a mention, not a violation.
  R4 FILE_SCOPE     a .swift file under Tests/ that does not import the product: a copy compiled
                    at file scope.
  R5 PRODUCT_BUILD  swift build / swift test / xcodebuild - the allowed route. Counted, not a
                    violation, so a legitimate harness is not reported as a liar.

R1 and R4 are the violations this gate fails on: they are the compiler-facing lie. R2/R3 are the
port class - a test that re-implements the product and asserts on its text - and are reported for
contain7 to convert, because a structural check on source is legitimate and only a human can tell
the two apart.

Exit: 0 clean, 1 violations (R1 or R4 present), 3 NOT_RUN (no Tests/ tree). --warn always exits 0.

What this gate cannot see, stated so its count is not read as coverage: a product path built at
run time from parts; a read done by a subprocess in a script the test does not name; a copy of
product logic re-typed in another language (the Python ports). Those are listed by hand in
Tests/HARNESS-CONTRACT.md, because no pattern separates a re-typed port from a fixture.
"""
import argparse
import os
import re
import sys

SUFFIXES = ('.py', '.sh', '.swift', '.js', '.m', '.rb')
COMMENT = re.compile(r'^\s*(?:#|//|\*)')
R2_PATH = re.compile(r'Sources[/\\]gor[/\\][^\s\'"`]*\.swift|["\']Sources["\']\s*[,/]\s*["\']gor["\']')
R2_READ = re.compile(r'\.read_text\(|\bopen\(|\bPath\(|\bcat\s|\bsubprocess\b|\bcheck_output\b|\bPopen\b')
R3 = re.compile(r'\.index\(|\[[^\]]*:[^\]]*\]|\bsed\s+-n\b|\bcut\s+-d\b|\bhead\s+-n\b')
R1 = re.compile(r'(?<![\w-])swiftc(?![\w-])|swift-frontend|xcrun[^\n]*swiftc')
R1_ARG = re.compile(r'\.swift|(?:^|\s)-o\s|--typecheck|-typecheck')
R5 = re.compile(r'\bswift\s+(?:build|test)\b|\bxcodebuild\b')
IMPORT_GOR = re.compile(r'^\s*(?:@testable\s+)?import\s+gor\b', re.M)


def collect(root):
    tests = os.path.join(root, 'Tests')
    if not os.path.isdir(tests):
        return None
    out = []
    for dirpath, dirnames, filenames in os.walk(tests):
        dirnames[:] = sorted(d for d in dirnames if d not in ('.build', '__pycache__'))
        for name in sorted(filenames):
            out.append(os.path.join(dirpath, name))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('root', nargs='?', default='.', help='the gor package root (the directory holding Tests/)')
    ap.add_argument('--warn', action='store_true', help='report and always exit 0')
    args = ap.parse_args()
    root = os.path.abspath(args.root)

    files = collect(root)
    if files is None:
        print('HARNESS_TRUTH NOT_RUN no Tests/ directory under %s' % root)
        return 0 if args.warn else 3

    findings = []
    mentions = 0
    builds = 0
    scanned = 0
    for path in files:
        if not path.endswith(SUFFIXES):
            continue
        scanned += 1
        rel = os.path.relpath(path, root)
        try:
            text = open(path, encoding='utf-8', errors='replace').read()
        except OSError as exc:
            print('HARNESS_TRUTH NOT_RUN cannot read %s: %s' % (rel, exc))
            return 0 if args.warn else 3
        lines = text.splitlines()
        code = [(i, l) for i, l in enumerate(lines, 1) if not COMMENT.match(l)]

        if rel.endswith('.swift') and not IMPORT_GOR.search(text):
            findings.append((rel, 1, 'R4', 'no import of the product: compiled at file scope'))
        if any(R5.search(l) for _, l in code):
            builds += 1

        reads = [(i, l) for i, l in code if R2_PATH.search(l)]
        if reads and R2_READ.search(text):
            findings.append((rel, reads[0][0], 'R2', reads[0][1].strip()[:150]))
            slices = [(i, l) for i, l in code if R3.search(l) and not R2_PATH.search(l)]
            if slices:
                findings.append((rel, slices[0][0], 'R3', slices[0][1].strip()[:150]))
        compiles = [(i, l) for i, l in code if R1.search(l) and R1_ARG.search(l)]
        if compiles:
            findings.append((rel, compiles[0][0], 'R1', compiles[0][1].strip()[:150]))
        elif any(R1.search(l) for _, l in code):
            mentions += 1

    counts = {k: sum(1 for f in findings if f[2] == k) for k in ('R1', 'R2', 'R3', 'R4')}
    for rel, line, rule, text in findings:
        print('%s %s:%d %s' % (rule, rel, line, text))
    print('HARNESS_TRUTH files=%d scanned=%d files_flagged=%d r1=%d r2=%d r3=%d r4=%d swiftc_mentions=%d product_builds=%d'
          % (len(files), scanned, len({f[0] for f in findings}),
             counts['R1'], counts['R2'], counts['R3'], counts['R4'], mentions, builds))
    if args.warn:
        return 0
    return 1 if (counts['R1'] or counts['R4']) else 0


if __name__ == '__main__':
    sys.exit(main())
