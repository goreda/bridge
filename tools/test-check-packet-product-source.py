#!/usr/bin/env python3
"""The packet product-source gate's own proof.

The refusal that matters was added on 2026-12-28 after three hand-cut packets carried 181 Swift files onto a public
branch. A gate that refuses everything is trivially red, so this proof asserts the REASON, not the exit code: the
message must say PACKET_PRODUCT_SOURCE_REFUSED, name the packet, and name the path. And the clean case is not optional -
a probe that only shows red proves the gate can say no, not that it can say yes.

There is no packet builder in this repository: packets are cut by hand and committed, so this is a proof against the
gate, not against a build step. That sentence is here because a later reader will otherwise assume a builder exists.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
CHECK = os.path.join(HERE, 'check-packet-product-source.py')
fails = 0


def fixture(files):
    d = tempfile.mkdtemp()
    for rel, text in files.items():
        p = os.path.join(d, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, 'w').write(text)
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
    return d


def run(d):
    p = subprocess.run([sys.executable, CHECK], cwd=d, capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


# 1. a packet carrying one Swift file is refused, and the refusal names the packet and the path.
d = fixture({'packets/dia-20261228-9999/probe-card/TASK.md': '# card\n',
             'packets/dia-20261228-9999/probe-card/files/Probe.swift': 'let x = 1\n'})
rc, out = run(d)
ok = rc != 0 and 'PACKET_PRODUCT_SOURCE_REFUSED' in out and 'dia-20261228-9999' in out and 'Probe.swift' in out
print('OK one Swift file in a packet is refused, and the packet and path are named' if ok
      else 'FAIL the refusal did not name what it refused: rc=%d %s' % (rc, out.strip()[:400]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

# 2. a packet carrying no Swift file is not refused by this rule - the clean case, which a probe that only shows red
#    would never check.
d = fixture({'packets/dia-20261228-9998/probe-clean/TASK.md': '# card\n',
             'packets/dia-20261228-9998/probe-clean/files/notes.md': 'no source here\n'})
rc, out = run(d)
ok = 'PACKET_PRODUCT_SOURCE_REFUSED' not in out
print('OK a packet with no Swift file is not refused by the Swift rule' if ok
      else 'FAIL a clean packet was refused: rc=%d %s' % (rc, out.strip()[:400]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

# 3. the branch that was removed: a packet carrying a Swift file AND a DISPATCH row naming a basis is still RED.
# This is the exact allowance deleted on 2026-12-28 (BLOCK 2536 supersedes the 2026-12-22 rule), and a deletion
# without a probe is how a branch comes back.
d = fixture({'packets/dia-20261228-9997/probe-basis/TASK.md': '# card\n',
             'packets/dia-20261228-9997/probe-basis/files/BasisProbe.swift': 'let y = 2\n',
             'docs/bridge/SOURCE-BASIS.tsv': 'packet\tclass\tlab\tdecision\n'
                                             'packets/dia-20261228-9997/probe-basis\tpre-decision\t1ns\t2026-12-22\n',
             'docs/DISPATCH.tsv': 'card\tlab\tpacket_commit\nprobe-basis\t1ns\tabc1234\n'})
rc, out = run(d)
ok = rc != 0 and 'PACKET_PRODUCT_SOURCE_REFUSED' in out and 'dia-20261228-9997' in out
print('OK a packet with a Swift file and a named basis is still refused' if ok
      else 'FAIL the removed basis branch still saves a packet: rc=%d %s' % (rc, out.strip()[:400]))
if not ok:
    fails += 1
shutil.rmtree(d, ignore_errors=True)

print('checks=3 fails=%d' % fails)
if fails:
    print('SELFTEST_FAIL')
    sys.exit(1)
print('SELFTEST_OK')
