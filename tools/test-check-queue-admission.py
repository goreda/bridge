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

# 3. THE TASK CARD THE RULE MUST NOT REFUSE (main, 2026-12-29). A card is cut before the lab writes anything, so at
#    cut time there is no patch to carry - only the name of what will come. Measured the same hour: this gate had never
#    admitted a task card; the two packets in the tree that carry no patch both left the judgement by another door.
d = packet({
    'LANDING.txt': 'assert test python3 tools/test-the-thing.py\n',
    'MANIFEST.tsv': 'path\tbytes\tsha256\trole\tstate\tremoved_by\nLANDING.txt\t40\t00\tcard\tpresent\t\n',
    'SPEC.md': 'Base: bridge 0a230557\n\nIntegrator: the desk. Target tree: goreda/bridge main.\n',
    'TASK.md': ('# probe-task\n\ndelivers: patch from the lab - the change and its proof file\n\n'
                'Read SPEC.md first.\n'),
    'files/pins.tsv': 'source\tshipped_file\tlines\tbytes\tsha256\twhat\nbridge 0a230557\t-\t-\t10\t00\tthe base\n',
})
codes, carried = m.check(d)
arm('a task card that names where its landing input will come from is not NO_PATCH_OR_KIND',
    carried == 'delivery' and 'NO_PATCH_OR_KIND' not in codes, 'carried=%r codes=%s' % (carried, codes))
shutil.rmtree(d, ignore_errors=True)

# 4. THE DECLARATION THAT SAYS NOTHING. `delivers:` with an empty value is not a statement about where the input comes
#    from; it is the word alone, and the word alone is the silence this rule exists to refuse.
d = packet({
    'LANDING.txt': 'assert something\n',
    'MANIFEST.tsv': 'path\tbytes\tsha256\trole\tstate\tremoved_by\nLANDING.txt\t20\t00\tpayload\tpresent\t\n',
    'SPEC.json': '{"integrator": "desk", "target_tree": "gav"}\n',
    'TASK.md': '# probe-empty\n\ndelivers:\n\nread on\n',
    'files/pins.tsv': 'source\tshipped_file\tlines\tbytes\tsha256\twhat\nbase\t-\t-\t10\t00\tx\n',
})
codes, carried = m.check(d)
arm('an empty `delivers:` line is not a delivery and is still refused',
    carried == '' and 'NO_PATCH_OR_KIND' in codes, 'carried=%r codes=%s' % (carried, codes))
shutil.rmtree(d, ignore_errors=True)

# 3. THE POSITIVE CONTROL (main, 2026-12-29). The gate had never said yes: every card in the tree predates
#    ADMIT_SINCE, so `ok` had only ever been 0 and "the gate admits nothing" and "nothing eligible has arrived" were
#    the same reading. A rule-era packet that meets every rule must produce QUEUE_ADMITTED and verdict=OK, or the
#    gate is only a refusal machine. The fixture is dated inside the rule's window on purpose.
import subprocess
root = tempfile.mkdtemp()
pdir = os.path.join(root, 'dia-20261229-0900', 'probe-admissible')
for rel, text in {
    'LANDING.txt': 'assert the helper lands a move\n',
    'MANIFEST.tsv': ('path\tbytes\tsha256\trole\tstate\tremoved_by\n'
                     'files/fixtures/move.patch\t10\t00\tpayload\tpresent\t\n'),
    'files/fixtures/move.patch': '--- a\n+++ b\n',
    'files/pins.tsv': 'path\tbase\tpins\nfiles/fixtures/move.patch\t0a230557\tfiles/fixtures/move.patch\n',
    'SPEC.json': '{"integrator": "desk", "target_tree": "gorav"}\n',
    'TASK.md': '# probe-admissible\n\nrunnable=no reason=a fixture: it carries no run.sh and says so\n',
}.items():
    fp = os.path.join(pdir, rel)
    os.makedirs(os.path.dirname(fp), exist_ok=True)
    open(fp, 'w', encoding='utf-8').write(text)
r = subprocess.run([sys.executable, os.path.join(HERE, 'check-queue-admission.py'), '--ref', pdir],
                   capture_output=True, text=True, cwd=HERE)
out = r.stdout + r.stderr
arm('a rule-era packet that meets every rule is ADMITTED, so the gate can say yes',
    r.returncode == 0 and 'QUEUE_ADMITTED' in out and 'verdict=OK' in out and 'ok=1' in out,
    'rc=%d %s' % (r.returncode, out.strip()[-300:]))
shutil.rmtree(root, ignore_errors=True)

# 4. THE THIRD BUCKET (main, 2026-12-29). A packet whose cut date cannot be read used to fall through to check()
#    and count as a judgement, so `judged` carried old-layout directories and rule-era packets in one number and
#    `None` was neither legacy nor a state. It is UNKNOWN now: counted, named, and out of the verdict.
root = tempfile.mkdtemp()
pdir = os.path.join(root, 'no-date-here', 'probe-undated')
os.makedirs(pdir, exist_ok=True)
open(os.path.join(pdir, 'LANDING.txt'), 'w').write('assert something\n')
r = subprocess.run([sys.executable, os.path.join(HERE, 'check-queue-admission.py'), '--ref', pdir],
                   capture_output=True, text=True, cwd=HERE)
out = r.stdout + r.stderr
arm('a packet with no readable cut date is UNKNOWN, not judged',
    'QUEUE_UNKNOWN' in out and 'unknown=1' in out and 'judged=0' in out,
    'rc=%d %s' % (r.returncode, out.strip()[-300:]))
shutil.rmtree(root, ignore_errors=True)

# 5. ONE PACKET, ONE NAME (main, 2026-12-29 09:45). `packets/<stamp>/<card>` is the layout, so the stamp directory is
#    where a packet sits, not the packet. Judged by its own basename it was a second identity for the same bytes: a
#    refusal recorded while the gate discovered packets carried the card's name, one recorded when the same packet was
#    named on the command line carried the stamp's, and a run that saw one cleared the other - printing
#    REFUSED_CLEARED for a packet it had just refused under the other name.
root = tempfile.mkdtemp()
stamp = os.path.join(root, 'dia-20261229-0900')
card = os.path.join(stamp, 'probe-inner-card')
os.makedirs(card, exist_ok=True)
open(os.path.join(card, 'LANDING.txt'), 'w').write('assert something\n')
open(os.path.join(card, 'SPEC.json'), 'w').write('{"integrator": "desk", "target_tree": "gorav"}\n')
r = subprocess.run([sys.executable, os.path.join(HERE, 'check-queue-admission.py'), '--ref', stamp],
                   capture_output=True, text=True, cwd=HERE)
out = r.stdout + r.stderr
named = [l for l in out.splitlines() if l.startswith('QUEUE_REFUSED') or l.startswith('QUEUE_ADMITTED')]
arm('a stamp directory named on the command line is judged as the card inside it, under the card name',
    bool(named) and 'probe-inner-card' in named[0] and 'dia-20261229-0900' not in named[0],
    'rc=%d lines=%s' % (r.returncode, named))
shutil.rmtree(root, ignore_errors=True)

# 6. A CLOSED CARD (main, 2026-12-29 09:47). A declined card carries no patch because that is what declining means, so
#    refusing it forever makes the gate red at everything again. Closed: counted, named with its status, out of the
#    verdict. Open: still red. Both arms on the same fixture, because an excuse that also excuses an open card is worse
#    than no excuse.
def closed_arm(status):
    root = tempfile.mkdtemp()
    card = os.path.join(root, 'packets', 'dia-20261229-0900', 'probe-declined')
    os.makedirs(card)
    open(os.path.join(card, 'LANDING.txt'), 'w').write('assert something\n')
    open(os.path.join(card, 'SPEC.json'), 'w').write('{"integrator": "desk", "target_tree": "gorav"}\n')
    os.makedirs(os.path.join(root, 'docs'))
    open(os.path.join(root, 'docs', 'DISPATCH.tsv'), 'w').write('card\tlab\tstatus\nprobe-declined\t1ns\t%s\n' % status)
    r = subprocess.run([sys.executable, os.path.join(HERE, 'check-queue-admission.py'), '--ref', card],
                       capture_output=True, text=True, cwd=root)
    out = r.stdout + r.stderr
    shutil.rmtree(root, ignore_errors=True)
    return r.returncode, out


rc, out = closed_arm('declined-at-base')
arm('a declined card is counted, names its status, and stays out of the verdict',
    rc == 0 and 'QUEUE_CLOSED_RED' in out and 'status=declined-at-base' in out
    and 'closed_red=1 (declined-at-base=1; counted for the record, not in rc)' in out and 'verdict=OK' in out,
    'rc=%d %s' % (rc, out.strip()[-400:]))

rc, out = closed_arm('returned')
arm('the same card with an open status is still refused',
    rc == 1 and 'QUEUE_REFUSED' in out and 'closed_red' not in out and 'verdict=RED' in out,
    'rc=%d %s' % (rc, out.strip()[-400:]))

# 8-10. THE RUNNABILITY LINE (main, 2026-12-29 10:09). A packet that cannot run says so, and the saying enters the
#     verdict: silence is refused, a stated reason is counted, and a packet whose own two files name different cards is
#     refused with both sentences printed.
def run_fixture(task="", batch="", runsh=False, spec='{"integrator": "desk", "target_tree": "gorav"}'):
    root = tempfile.mkdtemp()
    card = os.path.join(root, 'packets', 'dia-20261229-0900', 'probe-runnable')
    os.makedirs(card)
    open(os.path.join(card, 'LANDING.txt'), 'w').write('assert something\n')
    open(os.path.join(card, 'SPEC.json'), 'w').write(spec + '\n')
    open(os.path.join(card, 'files', 'pins.tsv') if os.path.isdir(os.path.join(card, 'files')) else os.path.join(card, 'MANIFEST.tsv'), 'a').close()
    os.makedirs(os.path.join(card, 'files'), exist_ok=True)
    open(os.path.join(card, 'files', 'pins.tsv'), 'w').write('path\tbase\tpins\na\t0a230557\ta\n')
    open(os.path.join(card, 'MANIFEST.tsv'), 'w').write('path\tbytes\tsha256\trole\tstate\tremoved_by\n')
    if task:
        open(os.path.join(card, 'TASK.md'), 'w').write(task)
    if batch:
        open(os.path.join(card, 'BATCH.md'), 'w').write(batch)
    if runsh:
        open(os.path.join(card, 'run.sh'), 'w').write('echo hi\n')
    r = subprocess.run([sys.executable, os.path.join(HERE, 'check-queue-admission.py'), '--ref', card],
                       capture_output=True, text=True, cwd=root)
    out = r.stdout + r.stderr
    shutil.rmtree(root, ignore_errors=True)
    return r.returncode, out


rc, out = run_fixture(task='# probe-runnable\n\nnothing says whether it runs\n')
arm('a packet with no run.sh and no runnable= line is refused, not passed silently',
    rc == 1 and 'NOT_RUNNABLE_UNSTATED' in out, 'rc=%d %s' % (rc, out.strip()[-300:]))

rc, out = run_fixture(task='# probe-runnable\n\nrunnable=no reason=it measures nothing and says so\n',
                     spec='{"integrator": "desk", "target_tree": "gorav", "kind": "report"}')
arm('a packet that states runnable=no with a reason is counted on the verdict line',
    rc == 0 and 'QUEUE_NOT_RUNNABLE' in out and 'not_runnable=1' in out and 'it measures nothing and says so' in out,
    'rc=%d %s' % (rc, out.strip()[-300:]))

rc, out = run_fixture(task='# card one\n\nrunnable=no reason=same\n', batch='# card two\n\nrunnable=no reason=same\n')
arm('TASK.md and BATCH.md naming different cards is refused, both sentences printed',
    rc == 1 and 'QUEUE_CONTRADICTS' in out and 'card one' in out and 'card two' in out and 'CONTRADICTS_SELF' in out,
    'rc=%d %s' % (rc, out.strip()[-400:]))

print('checks=10 fails=%d' % fails)
print('SELFTEST_OK' if fails == 0 else 'SELFTEST_FAILED')
sys.exit(1 if fails else 0)
