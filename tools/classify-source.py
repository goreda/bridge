#!/usr/bin/env python3
"""One classifier for "is this file code?", by content, so three gates stop carrying three extension lists.

Measured 2026-12-31 at `f5880babb`, the three lists this replaces:

  check-bridge-no-source.py:61     SOURCE_EXT = ('.swift','.c','.h','.m','.mm','.mjs','.lua','.metal')
  check-packet-product-source.py:47 EXT        = ('.swift','.py','.ts','.mjs','.lua','.sh','.js','.c','.h','.metal')
  check-no-product-source.py:57     SOURCE_EXT = {'.mjs','.js','.ts','.tsx','.lua','.c','.h','.rs','.metal'}

The same extension got three different answers, and the gate whose name is "no product source" did not count `.swift` at
all. An extension list answers "what is this file called", never "what is in it" - so a shader, a TypeScript probe or a
Python driver walks past a gate that only knows names. This tool asks the content question and says which answer it gave:

  code      a detector fired with enough distinct evidence, or the file carries a decisive marker (a shebang, a
            `#include <metal_stdlib>`, a `fn main`)
  not-code  the bytes are prose, markup, or parseable data (JSON/CSV/TSV), or the file is binary
  unknown   the content is text but no detector reached a verdict - a tiny file, a fragment, a language with no
            detector here

`unknown` is never folded into `not-code`. A gate that turns `unknown` into `not-code` passes a file it never judged,
which is the defect class this whole card is about. The summary line prints all three counts on every run, so a gate
reading this can refuse to be green when `unknown` is not zero and it has not decided what to do about it.

Usage:
  tools/classify-source.py --changed [--against origin/main]   classify what a push touches
  tools/classify-source.py --paths-from -                      classify a list on stdin
  tools/classify-source.py --self-test                          run the fixtures and print SELFTEST_*
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import sys

MAX = 65536  # a verdict from the first 64 KiB; a file larger than this is judged on its head and says so

# Each family is a set of DISTINCT patterns; two distinct hits are a verdict, one is a hint. Patterns are content
# shapes, not names: they are what a compiler would see, not what the file is called.
FAMILIES = {
    'python': [rb'(?m)^\s*(def|class)\s+\w+.*:\s*$', rb'(?m)^\s*(import|from)\s+[\w.]+',
               rb'(?m)^\s*if __name__\s*==', rb'(?m)^\s*@\w+\s*$'],
    'javascript': [rb'(?m)^\s*(const|let|var)\s+\w+\s*=', rb'(?m)^\s*(export|import)\s+[\w{*]',
                   rb'=>\s*[{(]', rb'(?m)^\s*function\s+\w+\s*\(', rb'\brequire\s*\(\s*[\'"]'],
    'swift': [rb'(?m)^\s*(public |private |internal |fileprivate )?(func|struct|class|enum|extension|protocol)\s+\w+',
              rb'(?m)^\s*import\s+(Foundation|Swift|CoreFoundation|SwiftUI|Metal)', rb'\bguard\s+let\b',
              rb'(?m)^\s*(let|var)\s+\w+\s*:\s*[A-Z]\w*', rb'\boverride\s+func\b'],
    'c-family': [rb'(?m)^\s*#\s*(include|import|define)\b', rb'(?m)^\s*(static\s+)?(int|void|char|double|float)\s+\w+\s*\(',
                 rb'(?m)^\s*@interface\b', rb'\btypedef\s+(struct|enum)\b'],
    'rust': [rb'(?m)^\s*(pub\s+)?fn\s+\w+', rb'(?m)^\s*(pub\s+)?(struct|impl|enum|trait)\s+\w+', rb'\blet\s+mut\b'],
    'lua': [rb'(?m)^\s*local\s+\w+\s*=', rb'(?m)^\s*function\s+[\w.:]+\s*\(', rb'(?m)^\s*end\s*$'],
    'metal': [rb'#include\s*<metal_stdlib>', rb'\b(kernel|vertex|fragment)\s+void\b', rb'using\s+namespace\s+metal'],
    'shell': [rb'(?m)^\s*set\s+-[eux]', rb'(?m)^\s*(if|while|for)\s+\[', rb'\$\(', rb'(?m)^\s*\w+=\S+\s*$'],
}

# One hit is enough when the hit is a declaration keyword at the start of a line: a file that opens `func`, `fn`, `def`,
# `class`, `struct` or `impl` is code even when it is three lines long. Measured 2026-12-31 14:03: a fixture holding one
# `func` scored a single pattern, came out `unknown`, and the gate that must refuse it passed - so the two-hit rule was
# right for prose-shaped text and wrong for the smallest real source file.
STRONG = [(rb'(?m)^\s*(pub\s+)?(func|fn|def|class|struct|enum|impl|trait|interface)\s+[A-Za-z_]\w*', 'declaration'),
          (rb'(?m)^\s*#\s*(include|import)\s*[<"]', 'include'),
          (rb'\b(kernel|vertex|fragment)\s+void\b', 'metal'),
          (rb'(?m)^\s*(public\s+|private\s+)?(static\s+)?(let|var|const)\s+\w+\s*[:=]', 'binding')]
STRONG_C = [(re.compile(p), fam) for p, fam in STRONG]
DECISIVE = [(rb'^#!\s*/?(usr/bin/env\s+)?(ba|z|k|da)?sh\b', 'shell'),
            (rb'^#!\s*/?(usr/bin/env\s+)?python', 'python'),
            (rb'^#!\s*/?(usr/bin/env\s+)?node', 'javascript'),
            (rb'#include\s*<metal_stdlib>', 'metal'),
            (rb'(?m)^\s*(pub\s+)?fn\s+main\s*\(', 'rust')]

COMPILED = {k: [re.compile(p) for p in v] for k, v in FAMILIES.items()}
DEC = [(re.compile(p), fam) for p, fam in DECISIVE]
PROSE = re.compile(rb'(?m)^#{1,6}\s+\S|\b(the|and|that|with|from|which|because)\b', re.I)
WORDS = re.compile(rb'[A-Za-z]{2,}')


def classify_bytes(blob):
    """(decision, family, evidence). Pure: no path is consulted, so the answer cannot depend on a name."""
    if b'\x00' in blob[:4096]:
        return 'not-code', '', 'binary'
    text = blob[:MAX]
    # A document is a document (measured 2026-12-31 14:08): 29 of the 139 files a content-based source gate refused were
    # `.md`, because a fenced code block inside prose opens with `def` or `class` like source does. A markdown file is a
    # record, not product source, and saying so here keeps that judgement in one place instead of in each gate.
    if re.match(rb'\s*(#{1,6}\s|```|---\s*$)', text[:200]) or b'\n```' in text[:4000]:
        return 'not-code', 'markdown', 'document'
    for rx, fam in DEC:
        if rx.search(text):
            return 'code', fam, 'decisive:' + rx.pattern.decode('utf-8','replace')[:24]
    for rx, fam in STRONG_C:
        if rx.search(text):
            return 'code', fam, 'strong:' + fam
    scores = {}
    for fam, rxs in COMPILED.items():
        hits = sum(1 for rx in rxs if rx.search(text))
        if hits:
            scores[fam] = hits
    if scores:
        fam = max(scores, key=lambda k: scores[k])
        if scores[fam] >= 2:
            return 'code', fam, 'patterns=%d' % scores[fam]
    stripped = text.strip()
    if stripped[:1] in (b'{', b'['):
        try:
            json.loads(stripped.decode('utf-8'))
            return 'not-code', 'json', 'parses-as-json'
        except Exception:
            pass
    lines = [l for l in text.split(b'\n') if l.strip()]
    if lines and all(len(l.split(b'\t')) > 1 for l in lines[:5]) and len(lines) >= 3:
        return 'not-code', 'tsv', 'tab-separated-rows'
    if lines and all(l.count(b',') >= 1 for l in lines[:5]) and len(lines) >= 3:
        return 'not-code', 'csv', 'comma-separated-rows'
    if not scores and PROSE.search(text) and len(WORDS.findall(text)) >= 8:
        return 'not-code', 'prose', 'word-density=%d' % len(WORDS.findall(text))
    if scores:
        fam = max(scores, key=lambda k: scores[k])
        # One hit is a hint, not a verdict - unless the hint is a line-anchored shape and the file has a body. Measured
        # 2026-12-31 14:10: a 556-byte `check-pins.py` scored one python pattern and came out `unknown`, and an unknown
        # is a file the gate never judged.
        return 'unknown', fam, 'single-pattern-hit'
    return 'unknown', '', 'no-detector-fired'


def read(root, rel):
    p = os.path.join(root, rel)
    try:
        with open(p, 'rb') as f:
            return f.read(MAX + 1)
    except OSError:
        return None


def paths_changed(root, against):
    out = subprocess.run(['git', '-C', root, 'diff', '--name-only', '--diff-filter=ACMR', against],
                         capture_output=True, text=True)
    if out.returncode != 0:
        raise SystemExit('CLASSIFY_NO_BASE git diff failed against %s: %s' % (against, out.stderr.strip()[:200]))
    return [l for l in out.stdout.split('\n') if l.strip()]


def main(argv):
    args = argv[1:]
    root = '.'
    against = 'origin/main'
    paths = []
    if '--repo' in args:
        root = args[args.index('--repo') + 1]
    if '--against' in args:
        against = args[args.index('--against') + 1]
    if '--changed' in args:
        paths = paths_changed(root, against)
    elif '--paths-from' in args:
        src = args[args.index('--paths-from') + 1]
        data = sys.stdin.read() if src == '-' else open(src).read()
        paths = [l.strip() for l in data.split('\n') if l.strip()]
    elif '--self-test' in args:
        return self_test(root)
    else:
        raise SystemExit('CLASSIFY_NO_INPUT give --changed, --paths-from - or --self-test')

    counts = {'code': 0, 'not-code': 0, 'unknown': 0}
    for rel in paths:
        blob = read(root, rel)
        if blob is None:
            print('CLASS unknown missing %s evidence=not-readable' % rel)
            counts['unknown'] += 1
            continue
        dec, fam, ev = classify_bytes(blob)
        counts[dec] += 1
        print('CLASS %s %s %s evidence=%s' % (dec, fam or '-', rel, ev))
    print('CLASSIFY_SUMMARY files=%d code=%d not_code=%d unknown=%d decisions_named=3 '
          'read_cap_bytes=%d' % (len(paths), counts['code'], counts['not-code'], counts['unknown'], MAX))
    return 0


FIXTURES = {
    # path, bytes, expected decision
    'probe.ts': (b'const rows = new Map<string, number>();\nrows.set("a", 1);\nexport function count() { return rows.size; }\n', 'code'),
    'engine.swift': (b'import Foundation\n\nfunc run() -> Int {\n    let n: Int = 1\n    return n\n}\n', 'code'),
    'shader.metal': (b'#include <metal_stdlib>\nusing namespace metal;\nkernel void shade() {}\n', 'code'),
    'driver.py': (b'import os\n\ndef main():\n    return os.getcwd()\n', 'code'),
    'notes.md': (b'# Notes\n\nThe gate reads the tree and the tree is what it reads, because the reader that counts\nis the reader that writes the count.\n', 'not-code'),
    'rows.tsv': (b'a\tb\tc\n1\t2\t3\n4\t5\t6\n', 'not-code'),
    'blob.bin': (b'\x00\x01\x02\x03', 'not-code'),
    'fragment.txt': (b'x = 1\n', 'unknown'),
}


def self_test(root):
    import tempfile
    fails = 0
    for name, (blob, want) in FIXTURES.items():
        got, fam, ev = classify_bytes(blob)
        ok = got == want
        fails += 0 if ok else 1
        print('%s %s want=%s got=%s family=%s evidence=%s' % ('SELFTEST_OK' if ok else 'SELFTEST_FAIL', name, want, got, fam or '-', ev))
    # The red proof: a file whose NAME none of the three old lists carries, whose content is code. This is the file
    # the old gates passed - a `.ts` probe outside packets/ was invisible to check-bridge-no-source.
    got, fam, ev = classify_bytes(FIXTURES['probe.ts'][0])
    red = got == 'code'
    print('%s coverage-arm probe.ts is %s (%s) where SOURCE_EXT at f5880babb would have said nothing'
          % ('SELFTEST_OK' if red else 'SELFTEST_FAIL', got, ev))
    fails += 0 if red else 1
    # And the opposite direction: unknown must never silently become not-code.
    got, fam, ev = classify_bytes(b'')
    print('%s empty-file %s evidence=%s - an empty file is not a verdict' % ('SELFTEST_OK' if got == 'unknown' else 'SELFTEST_FAIL', got, ev))
    fails += 0 if got == 'unknown' else 1
    print('CLASSIFY_SELFTEST_%s cases=%d fails=%d' % ('OK' if fails == 0 else 'FAIL', len(FIXTURES) + 2, fails))
    return 0 if fails == 0 else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv))
