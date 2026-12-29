#!/usr/bin/env python3
"""One mutant per bridge gate, one line each: does this gate go red on something it must refuse?

A green run says the tree agrees with the gate. It does not say the gate would catch a regression, and that difference
is the whole of the card this file answers. For each gate the probe applies a fixture the gate must refuse and prints
KILLED when it refuses it, VACUOUS when the gate's subject is not in this tree, and GATE FIXED when it does not.

Three gates, the ones this desk can read and run. The five gates the card names live in the gor product tree, which is
not in this repository, so they are not listed here as passes: a gate nobody here can run is not measured by being
named.
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
fails = 0


def line(state, gate, detail):
    print('%-12s %-34s %s' % (state, gate, detail))


def run(cmd, cwd=None, stdin=None):
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=cwd or HERE, input=stdin)
    return p.returncode, p.stdout + p.stderr


# 1. The no-source gate must refuse an incoming file that carries a product path and no row it can parse.
import tempfile
d = tempfile.mkdtemp()
os.makedirs(os.path.join(d, 'probe'), exist_ok=True)
open(os.path.join(d, 'probe', 'row.md'), 'w').write(
    'probe-card\tcut\t2026-12-29 the sink is Sources/GorAVPlaybackCore/AudioUnitSink.swift\n')
rc, out = run([sys.executable, os.path.join(HERE, 'check-bridge-no-source.py'), '--incoming', d])
if rc != 0 and 'NO_SOURCE_NOT_JUDGED' in out:
    line('KILLED', 'check-bridge-no-source.py', 'an incoming file it cannot parse is refused')
else:
    line('GATE FIXED', 'check-bridge-no-source.py', 'rc=%d, and the silent zero is back' % rc)
    fails += 1
import shutil
shutil.rmtree(d, ignore_errors=True)

# 2. The queue-admission gate must refuse a packet with no patch and no report declaration.
root = tempfile.mkdtemp()
pdir = os.path.join(root, 'dia-20261229-1000', 'probe-no-patch')
os.makedirs(pdir, exist_ok=True)
open(os.path.join(pdir, 'LANDING.txt'), 'w').write('assert test tools/test-gate-mutants.py\n')
open(os.path.join(pdir, 'SPEC.json'), 'w').write('{"integrator": "desk", "target_tree": "bridge"}\n')
rc, out = run([sys.executable, os.path.join(HERE, 'check-queue-admission.py'), '--ref', pdir])
if rc != 0 and 'NO_PATCH_OR_KIND' in out:
    line('KILLED', 'check-queue-admission.py', 'a packet with no patch and no report is refused')
else:
    line('GATE FIXED', 'check-queue-admission.py', 'rc=%d, and a bare packet would be admitted' % rc)
    fails += 1
shutil.rmtree(root, ignore_errors=True)

# 3. The landed gate must refuse a marker row whose availability is blank.
root = tempfile.mkdtemp()
disp = os.path.join(root, 'DISPATCH.tsv')
built = os.path.join(root, 'BUILT.tsv')
markers = os.path.join(root, 'MARKERS.tsv')
open(disp, 'w').write('card\tstatus\tbuilt\nprobe\tlanded\tbuilt\n')
open(built, 'w').write('card\ttree\tstate\tscope\tnote\nprobe\tgor\tbuilt\twhole-target\tnote\n')
open(markers, 'w').write('card\ttree\tfile\tmarker\tsource\tavailability\nprobe\tgor\tA.swift\tsymbol\tsrc\t\n')
rc, out = run([sys.executable, os.path.join(HERE, 'check-landed-built.py'), '--dispatch', disp, '--built', built,
               '--markers', markers])
if rc != 0:
    line('KILLED', 'check-landed-built.py', 'a marker with no availability is refused')
else:
    line('GATE FIXED', 'check-landed-built.py', 'rc=0, and a blank availability would pass')
    fails += 1
shutil.rmtree(root, ignore_errors=True)

print('checks=3 fails=%d' % fails)
print('SELFTEST_OK' if fails == 0 else 'SELFTEST_FAILED')
sys.exit(1 if fails else 0)
