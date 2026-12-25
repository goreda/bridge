#!/usr/bin/env python3
"""Rule 5's two cases: a bare sha in a public row is refused, a packet pin is not (main, 2026-12-25 05:25).

The blind spot this closes: before rule 5, check-bridge-no-source.py refused product paths and whole source files,
but a bare 12-hex or 40-hex prefix dropped into a row, naming no path and carrying no pin word, passed every rule.
Measured on the real tree the day the rule was written: findings=0 allow=15, so the hole had never been used - it
had only never been measured.

The fixtures are built in a temporary root under the population the rule names (docs/bridge/*.md), because a fixture
committed into that directory would be a public row this gate then has to excuse.
"""
import pathlib
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
GATE = HERE / 'check-bridge-no-source.py'

FAIL = """# a row whose only evidence is a base sha

| card | state | evidence |
| --- | --- | --- |
| card-a | returned | base 9f3c1a2b7d4e |
"""

PASS = """# a row pinned to a packet

| card | state | evidence |
| --- | --- | --- |
| card-b | dispatched | pin 9f3c1a2b7d4e, lab in2 |
"""


def run(root, rel):
    return subprocess.run([sys.executable, str(GATE), '--root', str(root), '--paths', rel],
                          capture_output=True, text=True)


def main():
    fails = []
    with tempfile.TemporaryDirectory() as d:
        root = pathlib.Path(d)
        (root / 'docs' / 'bridge').mkdir(parents=True)
        (root / 'docs' / 'bridge' / 'sha-fail.md').write_text(FAIL, encoding='utf-8')
        (root / 'docs' / 'bridge' / 'sha-pass.md').write_text(PASS, encoding='utf-8')

        # 1. MUST FAIL: a sha with no path and no pin word is evidence of a private byte.
        r = run(root, 'docs/bridge/sha-fail.md')
        if r.returncode != 1 or 'BARE_SHA_IN_RECORD' not in r.stdout:
            fails.append('fail case: expected rc=1 and BARE_SHA_IN_RECORD, got rc=%d %r' % (r.returncode, r.stdout))

        # 2. MUST PASS: the same sha, named as the pin the row is pinned to, is the allowed form.
        r = run(root, 'docs/bridge/sha-pass.md')
        if r.returncode != 0 or 'BARE_SHA_IN_RECORD' in r.stdout:
            fails.append('pass case: expected rc=0 and no finding, got rc=%d %r' % (r.returncode, r.stdout))

    for f in fails:
        print('FAIL', f)
    print('bridge_no_source_sha_cases=2 fail=%d' % len(fails))
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())
