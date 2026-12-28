#!/usr/bin/env python3
"""A SPEC whose absolute sentence does not name its own exception is a contradiction.

Usage: tools/check-spec-absolutes.py [--changed] [packet dir ...]

The 1445 cut of the mail-family card said "every failure keeps the status" in its promise and, one table below,
showed the 404 and 429 answers that keep no status at all. The reviewer found it; the gate set did not. A sentence
is an absolute when it carries a quantifier (every, all, any, always, never) and a promise verb (must, keeps,
carries, publishes, is a failure, is a success, is silence, is a record, returns). A SPEC is armed when it names an
exception anywhere - by the words except, exception, but not, unchanged, deliberate, does not apply, not covered or
status-less - and once armed, every absolute sentence has to name that exception in the same sentence. The gate
does not guess what the exception is: it reads the markers the SPEC itself uses.

Table rows are the shape contract, not the promise, and are not scanned as sentences. A SPEC with no exception
marker anywhere is not armed: an absolute that is genuinely absolute passes.

--changed reads the SPEC.md files this working tree adds or changes, which is how docs/bridge/precut.sh runs it.
"""
import argparse
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ABSOLUTE = re.compile(r'\b(every|all|any|always|never)\b', re.I)
PROMISE = re.compile(r'\b(must|shall|keeps?|carries?|carry|publishes?|returns?|is a failure|is a success|is silence|is a record)\b', re.I)
MARKER = re.compile(r'\b(except|exception|exceptions|but not|unchanged|deliberate|does not apply|not covered|status-less)\b', re.I)


def git(*args):
    p = subprocess.run(['git'] + list(args), cwd=str(ROOT), capture_output=True)
    return p.stdout.decode('utf-8', 'replace') if p.returncode == 0 else ''


def spec_text(path):
    return (ROOT / path).read_text(encoding='utf-8')


def sentences(text):
    """(line number, sentence) for prose sentences; table rows and fenced blocks are skipped."""
    out = []
    fenced = False
    buf, start = [], None
    for i, line in enumerate(text.split('\n'), 1):
        if line.strip().startswith('```'):
            fenced = not fenced
            continue
        if fenced:
            continue
        if line.strip().startswith('|'):
            if buf:
                out.append((start, ' '.join(buf)))
                buf, start = [], None
            continue
        stripped = line.strip()
        if not stripped:
            if buf:
                out.append((start, ' '.join(buf)))
                buf, start = [], None
            continue
        if start is None:
            start = i
        buf.append(stripped)
        while True:
            joined = ' '.join(buf)
            m = re.search(r'(?<=[.!?])\s+(?=[A-Z`(*])', joined)
            if not m:
                break
            head = joined[:m.start() + 1]
            out.append((start, head))
            buf = [joined[m.end():]]
            start = i
    if buf:
        out.append((start, ' '.join(buf)))
    return [(ln, s) for ln, s in out if s.strip()]


def check(path):
    text = spec_text(path)
    armed = bool(MARKER.search(text))
    problems = []
    if not armed:
        return problems, False
    for ln, s in sentences(text):
        if ABSOLUTE.search(s) and PROMISE.search(s) and not MARKER.search(s):
            problems.append((ln, s))
    return problems, True


def changed_specs():
    files = set()
    for args in (['diff', '--name-only', 'origin/main...HEAD'], ['diff', '--name-only', 'HEAD'], ['diff', '--name-only', '--cached']):
        for f in git(*args).split('\n'):
            if f.endswith('/SPEC.md') and f.startswith('packets/'):
                files.add(f)
    for f in git('ls-files', '--others', '--exclude-standard').split('\n'):
        if f.endswith('/SPEC.md') and f.startswith('packets/'):
            files.add(f)
    return sorted(files)


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--changed', action='store_true')
    ap.add_argument('paths', nargs='*')
    a = ap.parse_args(argv[1:])
    if a.changed and a.paths:
        ap.error('give paths or --changed, not both')
    paths = a.paths or changed_specs()
    if a.changed and not paths:
        print('SPEC_ABSOLUTES_NO_CUT_PENDING no SPEC in this cut, so no absolute to read')
        return 0
    # A named path that is not there is not an empty scope: it is a bad argument, and passing it green is how a
    # reader learns the gate ran when it never read anything. The legitimate work it must not refuse: no path at
    # all, which is the --changed or tree-wide run, and a path that exists and carries no SPEC.md.
    missing = [p for p in paths if not (ROOT / p).exists()]
    if missing:
        for p in missing:
            print('SPEC_ABSOLUTES_PATH_NOT_FOUND %s - the path named is not in the tree, so nothing was read' % p)
        return 1
    specs = []
    for p in paths:
        f = ROOT / p
        if f.is_dir():
            f = f / 'SPEC.md'
        if f.is_file():
            try:
                specs.append(str(f.relative_to(ROOT)))
            except ValueError:
                specs.append(str(f))
    if not specs:
        # 2026-12-25 (main): this branch printed NO_SPEC and no OK line at all, so a clean run and an empty scope
        # were told apart only by reading the wording. Both lines print now, and the pass line carries the count.
        print('SPEC_ABSOLUTES_NO_SPEC nothing to read')
        # 2026-12-25 (main): no SPEC in scope is true, and it is not a pass. The verdict word says NOTHING and the
        # line carries scope=empty, so a green cannot be read off a run that looked at nothing.
        print('SPEC_ABSOLUTES_NOTHING specs=0 (no spec file in scope)')
        return 0
    fail = 0
    for p in specs:
        problems, armed = check(p)
        if problems:
            fail += 1
            for ln, s in problems:
                print('SPEC_ABSOLUTE_FAIL %s:%d the absolute sentence names no exception: %s' % (p, ln, s[:220]))
    if fail:
        print('SPEC_ABSOLUTES_RED specs=%d fail=%d' % (len(specs), fail))
        return 1
    print('SPEC_ABSOLUTES_OK specs=%d' % len(specs))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
