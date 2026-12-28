#!/usr/bin/env python3
"""The locator gate's own proof.

Eight arms. The first two are the legitimate work the rule must not refuse (rule 52): a token that resolves in this
repository is a place the reader can reach, and a packet path the tree carries is the same. The rest are the refusals:
a new surface, a surface that grew, a packet path the tree does not carry, an absent ceiling, and - the one that makes
the ceiling a ceiling and not a baseline - a surface that paid debt must be able to land while its slack is named.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-public-locators.py')
fails = 0


def build(files, ceiling=None, commit=None):
    """A fixture repository: the files given, an optional ceiling, and git's index so the gate can list them."""
    d = tempfile.mkdtemp()
    for rel, text in files.items():
        p = os.path.join(d, rel)
        os.makedirs(os.path.dirname(p) or d, exist_ok=True)
        open(p, 'w').write(text)
    if ceiling is not None:
        p = os.path.join(d, 'docs/bridge/PUBLIC-LOCATOR-CEILING.tsv')
        os.makedirs(os.path.dirname(p), exist_ok=True)
        body = ['# fixture ceiling', 'surface\toccurrences\tdistinct']
        body += ['%s\t%d\t%d' % row for row in ceiling]
        open(p, 'w').write('\n'.join(body) + '\n')
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
    return d


def run(d):
    p = subprocess.run([sys.executable, CHECK, d], capture_output=True, text=True)
    return p.returncode, p.stdout


def arm(name, d, want_rc, want_in_out):
    global fails
    rc, out = run(d)
    ok = (rc == want_rc if want_rc is not None else rc != 0) and all(w in out for w in want_in_out)
    print(('OK ' if ok else 'FAIL ') + name + ('' if ok else ': rc=%d want_rc=%s out=%s' % (rc, want_rc, out.strip()[:400])))
    if not ok:
        fails += 1
    shutil.rmtree(d, ignore_errors=True)
    return out


# 1. a token that resolves here is a place the reader CAN reach: the rule must not refuse it.
d = build({'docs/a.md': 'placeholder\n', 'docs/b.md': 'the token source\n'}, ceiling=[])
blob = subprocess.run(['git', '-C', d, 'ls-files', '-s', 'docs/b.md'], capture_output=True, text=True).stdout.split()[1]
open(os.path.join(d, 'docs/a.md'), 'w').write('see %s for the file\n' % blob)
subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
arm('a token that resolves in this repository passes', d, 0, ['findings=0', 'PUBLIC_LOCATORS_OK'])

# 2. a packet path the tree carries is a place the reader can reach.
d = build({'docs/a.md': 'see packets/dia-1/card/TASK.md\n', 'packets/dia-1/card/TASK.md': 'x\n'}, ceiling=[])
arm('a packet path the tree carries passes', d, 0, ['findings=0'])

# 3. a surface that is not in the ceiling is new work nobody reviewed.
d = build({'docs/new.md': 'pin deadbeef1 here\n'}, ceiling=[])
arm('a surface absent from the ceiling is refused', d, 1, ['LOCATOR_HEX', 'surfaces_new=1', 'PUBLIC_LOCATORS_RED'])

# 4. a surface above its row grew.
d = build({'docs/a.md': 'pins deadbeef1 and cafe1234\n'}, ceiling=[('docs/a.md', 1, 1)])
arm('a surface above its ceiling is refused', d, 1, ['surfaces_grew=1', 'PUBLIC_LOCATORS_RED'])

# 5. a surface below its row paid debt: it lands, and the slack is named.
d = build({'docs/a.md': 'pin deadbeef1\n'}, ceiling=[('docs/a.md', 2, 2)])
arm('a surface below its ceiling lands and names its slack', d, 0, ['CEILING_SLACK', 'PUBLIC_LOCATORS_OK'])

# 6. a packet path this tree does not carry points at something the reader cannot open.
d = build({'docs/a.md': 'see packets/dia-9/nowhere/files/x.swift\n'}, ceiling=[])
arm('a packet path the tree does not carry is refused', d, 1, ['LOCATOR_PACKET', 'PUBLIC_LOCATORS_RED'])

# 7. a 64-hex content digest is published on purpose and is not a locator.
d = build({'docs/a.md': 'digest ' + 'a' * 64 + '\n'}, ceiling=[])
arm('a 64-hex content digest passes', d, 0, ['findings=0'])

# 8. the ceiling absent is not a green over nothing.
d = build({'docs/a.md': 'pin deadbeef1\n'}, ceiling=None)
arm('an absent ceiling is refused', d, 1, ['NO_CEILING', 'PUBLIC_LOCATORS_RED'])

# 9. the dispatch pin columns are bridge commits by design and are skipped by name.
d = build({'docs/DISPATCH.tsv': 'card\tpacket_commit\nc1\tdeadbeef1\n'}, ceiling=[])
arm('a dispatch pin column is skipped by name', d, 0, ['findings=0'])

print('checks=9 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
