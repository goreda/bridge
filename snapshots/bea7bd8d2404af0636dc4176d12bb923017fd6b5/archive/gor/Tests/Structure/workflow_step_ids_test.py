"""A step id that appears twice inside one job makes every later measurement read the wrong step.

Measured, not hypothetical: a second `id: mtarget` step was left in mac-compile.yml and the
fixtures extracted and exercised the old step while the new one was assumed to be under test.
GitHub rejects duplicate ids within a job at dispatch time, so it surfaces as a broken
workflow; the extraction that silently took the first match is the dangerous half.

Scope: ids are unique per JOB, not per file (gorav-mac.yml reuses `id: ref` in two different
jobs, which is legal), so the scan resets at every job header. A regex that stops matching
must not read as clean, so the scan also fails when it finds no ids at all.
"""
import re
import sys
from pathlib import Path

ID = re.compile(r'^\s+id:\s*([A-Za-z0-9_-]+)\s*$')
JOB = re.compile(r'^  ([A-Za-z0-9_-]+):\s*$')


def find_root(start):
    for d in [start] + list(start.parents):
        if (d / 'archive/gor').is_dir() and (d / '.github/workflows').is_dir():
            return d
    raise SystemExit('NOT_RUN: no tree above %s holds archive/gor and .github/workflows' % start)


ROOT = find_root(Path(__file__).resolve().parent)
WORKFLOWS = sorted((ROOT / '.github/workflows').glob('*.yml'))


def scan(text):
    """[(job, id, line)] for every step id, plus the number of jobs seen."""
    jobs, cur, in_jobs = [], None, False
    for n, line in enumerate(text.splitlines(), 1):
        if line.rstrip() == 'jobs:':
            in_jobs = True
            continue
        if not in_jobs:
            continue
        m = JOB.match(line)
        if m:
            cur = m.group(1)
            jobs.append(cur)
            continue
        m = ID.match(line)
        if m:
            yield cur, m.group(1), n


def check(paths):
    bad, total = [], 0
    for p in paths:
        seen = {}
        for job, sid, n in scan(p.read_text()):
            total += 1
            seen.setdefault((job, sid), []).append(n)
        for (job, sid), lines in sorted(seen.items()):
            if len(lines) > 1:
                bad.append('%s: job %r has id %r %d times (lines %s)'
                           % (p.name, job, sid, len(lines), ', '.join(map(str, lines))))
    if total == 0:
        bad.append('no step ids found in %d workflow file(s): the scan is not looking at the right thing'
                   % len(paths))
    return bad, total


def main(argv):
    if '--self-test' in argv:
        src = (ROOT / '.github/workflows/mac-compile.yml').read_text()
        lines = src.splitlines()
        at = next(i for i, l in enumerate(lines) if ID.match(l))
        dup = '\n'.join(lines[:at + 1] + [lines[at]] + lines[at + 1:]) + '\n'
        tmp = Path('/tmp/dup-id-workflow.yml')
        tmp.write_text(dup)
        bad, _ = check([tmp])
        caught = any('has id' in b and '2 times' in b for b in bad)
        # The same id in a different job is legal and must not be reported.
        two_jobs = ('jobs:\n  a:\n    steps:\n      - name: x\n        id: same\n'
                    '  b:\n    steps:\n      - name: y\n        id: same\n')
        tmp2 = Path('/tmp/two-job-workflow.yml')
        tmp2.write_text(two_jobs)
        ok2, n2 = check([tmp2])
        clean = not ok2 and n2 == 2
        print('%s duplicate inside one job is caught (%s)'
              % ('SELF-TEST PASS' if caught else 'SELF-TEST FAIL', bad[0] if bad else 'nothing reported'))
        print('%s the same id in two jobs is allowed (%d ids, %s)'
              % ('SELF-TEST PASS' if clean else 'SELF-TEST FAIL', n2, ok2 or 'clean'))
        return 0 if caught and clean else 1
    bad, total = check(WORKFLOWS)
    for b in bad:
        print('FAIL %s' % b)
    print('workflow-step-ids %s (%d ids in %d files)'
          % ('PASS' if not bad else 'FAIL', total, len(WORKFLOWS)))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
