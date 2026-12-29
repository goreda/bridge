#!/usr/bin/env python3
"""The queue-admission gate's own proof for the patch search: a packet's manifest decides what it carries.

Two arms, in both directions, because a search that only grows proves nothing:

  1. a packet whose MANIFEST names five patches under files/fixtures/ carries a patch -> no NO_PATCH_OR_KIND
  2. a packet with no patch and no report declaration is still refused -> NO_PATCH_OR_KIND

The first arm is the one that was missing. The gate searched `*.patch` and `files/*.patch` only, so a real packet
with its patches one directory deeper read as carrying none and was refused for the wrong reason (measured
2026-12-28 on packets/dia-20261225-0801/implement-the-landing-helper-can-land-a-move). The manifest is the packet's
own statement of its payload; a glob is a guess about layout.

Against the previous gate the first arm fails and the second passes, which is the shape a two-way arm needs.
"""
import importlib.util
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
fails = 0


def load(path):
    spec = importlib.util.spec_from_file_location('qa', path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def packet(files):
    d = tempfile.mkdtemp()
    for rel, text in files.items():
        p = os.path.join(d, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, 'w', encoding='utf-8').write(text)
    return d


def arm(name, ok, detail=''):
    global fails
    print(('OK %s' % name) if ok else ('FAIL %s: %s' % (name, detail)))
    if not ok:
        fails += 1


m = load(os.path.join(HERE, 'check-queue-admission.py'))

# 1. THE WORK THE SEARCH MUST NOT REFUSE. Patches live under files/fixtures/, named by the packet's own manifest.
d = packet({
    'LANDING.txt': 'assert the helper lands a move\n',
    'MANIFEST.tsv': ('path\tbytes\tsha256\trole\tstate\tremoved_by\n'
                     'files/fixtures/move.patch\t10\t00\tpayload\tpresent\t\n'
                     'files/fixtures/modify.patch\t10\t00\tpayload\tpresent\t\n'),
    'files/fixtures/move.patch': '--- a\n+++ b\n',
    'files/fixtures/modify.patch': '--- a\n+++ b\n',
    'SPEC.json': '{"integrator": "desk", "tree": "gorav"}\n',
})
codes, carried = m.check(d)
arm('a manifest-named patch one directory deeper is a patch, not NO_PATCH_OR_KIND',
    carried == 'patch' and 'NO_PATCH_OR_KIND' not in codes, 'carried=%r codes=%s' % (carried, codes))
shutil.rmtree(d, ignore_errors=True)

# 2. THE REFUSAL THAT MUST STAY. No patch anywhere and no report declaration is still a refusal.
d = packet({
    'LANDING.txt': 'assert something\n',
    'MANIFEST.tsv': 'path\tbytes\tsha256\trole\tstate\tremoved_by\nLANDING.txt\t20\t00\tpayload\tpresent\t\n',
    'SPEC.json': '{"integrator": "desk", "tree": "gorav"}\n',
})
codes, carried = m.check(d)
arm('a packet with no patch and no report declaration is still refused',
    carried == '' and 'NO_PATCH_OR_KIND' in codes, 'carried=%r codes=%s' % (carried, codes))
shutil.rmtree(d, ignore_errors=True)

print('checks=2 fails=%d' % fails)
print('SELFTEST_OK' if fails == 0 else 'SELFTEST_FAILED')
sys.exit(1 if fails else 0)
