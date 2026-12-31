#!/usr/bin/env python3
"""The two queue gates must not print a pass over an empty scope, and must still refuse a real fault.

WHAT THIS MEASURES (main, 2026-12-31 11:32): a gate whose scope is empty cannot print OK and exit 0. It prints its
own NOTHING_TO_MEASURE line with the scope it looked for and the count it found, so the pass line of the whole push
can tell "measured and clean" from "measured nothing" without anyone opening a log.

Each arm builds a fixture in a temp directory and runs the REAL gate against it. No arm asserts on prose: the last
line's verdict class is computed by tools/verdict-class.sh, which is the same function prepush uses, so an arm that
passes here passes for the same reason the push counts it.

Arms:
  1. check-queue-row-agrees, tree mode, no cut row      -> QUEUE_AGREES_NOTHING_TO_MEASURE, rc 0, class not-measured
  2. check-queue-row-agrees, --changed, a cut row with no packet -> QUEUE_AGREES_RED, rc 1 (a real fault stays red)
  3. check-queue-row-agrees, --changed, a row this push adds that is not cut -> NOTHING_TO_MEASURE, rc 0
  4. check-queue-admission, --ref, no added packet      -> QUEUE_ADMISSION_NOTHING_TO_MEASURE, rc 0, class not-measured
  5. the same two lines through verdict-class.sh        -> not-measured, never ok

Exit 0 only when every arm holds; prints one line per arm and SELFTEST_OK at the end.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
GATE_ROWS = HERE / 'check-queue-row-agrees.py'
GATE_ADMISSION = HERE / 'check-queue-admission.py'
CLASS = HERE / 'verdict-class.sh'

fails = []


def run(cmd, cwd, env=None):
    p = subprocess.run(cmd, cwd=str(cwd), capture_output=True, text=True, env=env, timeout=120)
    lines = [l for l in p.stdout.splitlines() if l.strip()]
    return p.returncode, (lines[-1] if lines else ''), p.stdout


def verdict_class(line):
    p = subprocess.run(['sh', str(CLASS), line], capture_output=True, text=True, timeout=60)
    return p.stdout.strip()


def arm(name, ok, detail):
    print(('ARM_OK   ' if ok else 'ARM_FAIL ') + name + ' - ' + detail)
    if not ok:
        fails.append(name)


def fixture(tmp, queue_text, dispatch_text, git=False, commit_base=None):
    d = Path(tmp)
    (d / 'docs').mkdir(parents=True, exist_ok=True)
    (d / 'docs' / 'DISPATCH.tsv').write_text(dispatch_text, encoding='utf-8')
    (d / 'QUEUE-1NS.md').write_text(queue_text, encoding='utf-8')
    if git:
        env = dict(os.environ, GIT_CONFIG_GLOBAL='/dev/null', GIT_AUTHOR_NAME='t', GIT_AUTHOR_EMAIL='t@t',
                   GIT_COMMITTER_NAME='t', GIT_COMMITTER_EMAIL='t@t')
        subprocess.run(['git', 'init', '-q', '-b', 'main'], cwd=str(d), env=env, check=True)
        subprocess.run(['git', 'add', '-A'], cwd=str(d), env=env, check=True)
        subprocess.run(['git', 'commit', '-q', '-m', 'base'], cwd=str(d), env=env, check=True)
        if commit_base:
            (d / 'QUEUE-1NS.md').write_text(commit_base, encoding='utf-8')
    return d


HEADER = '| Card | state | evidence |\n| --- | --- | --- |\n'
DISPATCH_HEADER = 'card\tstatus\n'


def main():
    tmp = tempfile.mkdtemp(prefix='queuegates-')
    try:
        # 1. no cut row in the file at all: the scope is empty and the gate must say so, not print OK.
        d = fixture(tmp, HEADER + '| some-card | landed | x |\n', DISPATCH_HEADER + 'some-card\tlanded\n')
        rc, last, _ = run([sys.executable, str(GATE_ROWS)], d)
        arm('rows/empty-scope', rc == 0 and 'QUEUE_AGREES_NOTHING_TO_MEASURE' in last
            and verdict_class(last) == 'not-measured', 'rc=%d class=%s last=%s' % (rc, verdict_class(last), last[:90]))

        # 2. a cut row this push adds, with no packet: the real fault the gate exists for stays red.
        base = HEADER + '| some-card | landed | x |\n'
        d = fixture(tmp + '/red', base, DISPATCH_HEADER + 'ghost-card\tcut\n', git=True, commit_base=base)
        (d / 'QUEUE-1NS.md').write_text(base + '| ghost-card | cut | nothing here |\n', encoding='utf-8')
        rc, last, out = run([sys.executable, str(GATE_ROWS), '--changed', '--against', 'HEAD'], d)
        arm('rows/missing-packet-red', rc == 1 and 'QUEUE_AGREES_RED' in last and 'QUEUE_ROW_NO_PACKET' in out,
            'rc=%d last=%s' % (rc, last[:90]))

        # 3. the same push shape with a row that is not cut: nothing to judge, and it says so.
        d = fixture(tmp + '/landed', base, DISPATCH_HEADER + 'other-card\tlanded\n', git=True, commit_base=base)
        (d / 'QUEUE-1NS.md').write_text(base + '| other-card | landed | packet landed |\n', encoding='utf-8')
        rc, last, _ = run([sys.executable, str(GATE_ROWS), '--changed', '--against', 'HEAD'], d)
        arm('rows/added-row-not-cut', rc == 0 and 'QUEUE_AGREES_NOTHING_TO_MEASURE' in last
            and verdict_class(last) == 'not-measured', 'rc=%d class=%s last=%s' % (rc, verdict_class(last), last[:90]))

        # 4. queue-admission with no packet added by this push: packets=0 is not a pass.
        d = fixture(tmp + '/adm', HEADER, DISPATCH_HEADER, git=True)
        rc, last, out = run([sys.executable, str(GATE_ADMISSION), '--ref', 'HEAD'], d)
        arm('admission/empty-scope', rc == 0 and 'QUEUE_ADMISSION_NOTHING_TO_MEASURE' in last
            and verdict_class(last) == 'not-measured', 'rc=%d class=%s last=%s' % (rc, verdict_class(last), last[:90]))

        # 5. the classifier maps both words to not-measured, never to ok: that is what keeps them out of the green.
        for line in ('QUEUE_AGREES_NOTHING_TO_MEASURE scope=changed judged=0',
                     'QUEUE_ADMISSION_NOTHING_TO_MEASURE verdict=nothing packets=0 judged=0'):
            arm('class/%s' % line.split()[0], verdict_class(line) == 'not-measured', verdict_class(line))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    if fails:
        print('SELFTEST_FAILED %d arm(s): %s' % (len(fails), ','.join(fails)))
        return 1
    print('SELFTEST_OK')
    return 0


if __name__ == '__main__':
    sys.exit(main())
