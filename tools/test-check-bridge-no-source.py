#!/usr/bin/env python3
"""The no-product-source gate's own proof: one arm that refuses, one arm that passes.

A gate that only ever refuses proves it can say no. This probe runs both directions, and the red arms assert the
REASON and the file name, not the exit code - an exit code alone cannot tell a correct refusal from a crash.

There is no packet builder in this repository: packets are cut by hand and committed. So this is a probe against the
GATE, not against a build step, and that sentence is here because a later reader will otherwise assume a builder
exists.

The fixture is self-contained on purpose: the gate reads its allow lists, its list-debt and its inventory from the
directory the script sits in, so each arm copies the gate and its three data files into the fixture's own tools/ and
runs the copy. A fixture that leaned on this repository's allow list would be judging the real tree's exemptions
against a synthetic one - measured 2026-12-28 17:40: with --root pointed at a clean two-file tree, the real allow list
produced list_stale=2646 list_bad=2585 and exit=1, which is a refusal about the wrong tree.

Arms:
  1. clean tree                                  -> exit 0, findings=0, no refusal line
  2. a record naming a literal product path       -> NO_SOURCE_REFUSED + PRODUCT_PATH_IN_RECORD + the file
  3. a source file naming the product             -> refused, and the file is named
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = 'check-bridge-no-source.py'
# The gate imports these from its own directory and reads these five beside itself. An empty list is a list that
# exempts nothing, which is what a fixture wants.
SUPPORT = ['git_depth.py', 'gatebase.py']
DATA = ['bridge-no-source-allow.tsv', 'bridge-no-source-allow-r4.tsv', 'bridge-no-source-sha-allow.tsv',
        'bridge-no-source-list-debt.tsv']
fails = 0


def fixture(files):
    d = tempfile.mkdtemp()
    os.makedirs(os.path.join(d, 'tools'), exist_ok=True)
    shutil.copy(os.path.join(HERE, GATE), os.path.join(d, 'tools', GATE))
    # The gate decides source by content since 2026-12-31, so its fixture has to carry the classifier it calls - the same
    # way it carries its data files. A fixture without it would test a gate that cannot run at all.
    shutil.copy(os.path.join(HERE, 'classify-source.py'), os.path.join(d, 'tools', 'classify-source.py'))
    for name in SUPPORT:
        shutil.copy(os.path.join(HERE, name), os.path.join(d, 'tools', name))
    for name in DATA:
        open(os.path.join(d, 'tools', name), 'w').write('')
    for rel, text in files.items():
        p = os.path.join(d, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, 'w').write(text)
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
    subprocess.run(['git', '-C', d, '-c', 'user.email=t@l', '-c', 'user.name=t', 'commit', '-q', '-m', 'fixture'],
                   capture_output=True)
    # The gate refuses to judge a tree whose inventory it cannot compare against, so the fixture writes its own -
    # the same command the real tree uses, on the fixture's own contents.
    subprocess.run([sys.executable, os.path.join(d, 'tools', GATE), '--root', d, '--write-inventory'],
                   capture_output=True, text=True)
    return d


def run(d):
    p = subprocess.run([sys.executable, os.path.join(d, 'tools', GATE), '--root', d],
                       capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


def check(name, ok, detail):
    global fails
    print(('OK %s' % name) if ok else ('FAIL %s: %s' % (name, detail)))
    if not ok:
        fails += 1


# 1. CLEAN. Without this arm the probe would pass on a gate that refuses everything, which is the failure a
#    one-armed probe cannot see.
d = fixture({'returns/probe-clean/NOTE.md': '# a note\n\nnothing about the product tree lives here\n',
             'packets/dia-20261228-9997/probe-clean/TASK.md': '# card\n'})
rc, out = run(d)
check('a clean tree passes, and the verdict line says findings=0',
      rc == 0 and 'findings=0' in out and 'NO_SOURCE_REFUSED' not in out,
      'rc=%d %s' % (rc, out.strip()[-400:]))
shutil.rmtree(d, ignore_errors=True)

# 2. RED, rule 4: a ROW (not a prose line - the rule reads rows) dated on or after RULE4_FROM and naming a literal
#    product path. The refusal must name the file and the reason, so a crash and a correct refusal cannot be confused.
d = fixture({'returns/probe-dirty/rows.tsv':
             'card\tstate\tnote\n'
             'probe-card\tcut\t2026-12-28 the sink is Sources/GorAVPlaybackCore/AudioUnitSink.swift\n'})
rc, out = run(d)
check('a dated row naming a literal product path is refused, and the file and the reason are named',
      rc != 0 and 'NO_SOURCE_REFUSED' in out and 'PRODUCT_PATH_IN_RECORD' in out and 'rows.tsv' in out,
      'rc=%d %s' % (rc, out.strip()[-400:]))
shutil.rmtree(d, ignore_errors=True)

# 3. RED, second shape: a whole source file, not a record. The path carries the product component, which is what the
#    gate reads before it opens the file.
d = fixture({'probe/Sources/Probe.swift': 'let x = 1\n'})
rc, out = run(d)
check('a whole source file under a product component is refused, and the file and the reason are named',
      rc != 0 and 'NO_SOURCE_REFUSED' in out and 'WHOLE_SOURCE_FILE' in out and 'Probe.swift' in out,
      'rc=%d %s' % (rc, out.strip()[-400:]))
shutil.rmtree(d, ignore_errors=True)

# 4. RED, the incoming path (2026-12-29). A file about to be added that carries a product path and no row this
#    gate can parse used to print findings=0, which a reader hears as "clean" when nothing was judged. Measured
#    that day: a tab-separated line inside a .md parses as no row, while the same content as a markdown table row
#    or in a .tsv is judged and refused. The arm asserts the new line and the file name, not just the exit code.
d = fixture({'probe/row.md': 'probe-card\tcut\t2026-12-29 the sink is Sources/GorAVPlaybackCore/AudioUnitSink.swift\n'})
inc = tempfile.mkdtemp()
os.makedirs(os.path.join(inc, 'probe'), exist_ok=True)
open(os.path.join(inc, 'probe', 'row.md'), 'w').write(
    'probe-card\tcut\t2026-12-29 the sink is Sources/GorAVPlaybackCore/AudioUnitSink.swift\n')
p2 = subprocess.run([sys.executable, os.path.join(d, 'tools', GATE), '--root', d, '--incoming', inc],
                    capture_output=True, text=True)
out2 = p2.stdout + p2.stderr
check('an incoming file with product paths and no parseable row is refused by name, not reported clean',
      p2.returncode != 0 and 'NO_SOURCE_NOT_JUDGED' in out2 and 'row.md' in out2,
      'rc=%d %s' % (p2.returncode, out2.strip()[-400:]))
shutil.rmtree(d, ignore_errors=True)
shutil.rmtree(inc, ignore_errors=True)

print('checks=4 fails=%d' % fails)
print('SELFTEST_OK' if fails == 0 else 'SELFTEST_FAILED')
sys.exit(1 if fails else 0)
