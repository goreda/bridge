#!/usr/bin/env python3
"""Rule 35's bridge branch, in both directions.

Rule 35 asks a card for `file:`, `station:` and `new file:` - three coordinates that say which product file a change
lands in and how a snapshot proves it. A card cut on the bridge has no product snapshot and no module, so the rule as
written could not be satisfied by any bridge card: measured 2026-12-29, `implement-a-gate-proves-it-can-fail` (cut
2026-12-27) and the certificate card cut that day were both red on that line, and neither could have been anything
else. A rule that reds every card of a kind is not measuring that kind.

The branch translates the question instead of dropping it: a bridge card answers with the paths under this tree it
changes, or with the `delivers:` line that names where its landing input comes from. Four arms:

  1. a bridge card carrying `delivers:` is measured by the branch, not refused for the three product lines;
  2. a bridge card naming bridge paths is measured the same way;
  3. a bridge card naming neither is STILL REFUSED, and the refusal says what it wanted;
  4. a product card is untouched: with no three lines it is refused in the product form, so the branch did not become
     a door any card can walk through by naming a base.

Against the previous gate, arms 1 and 2 fail (both were refused) and 3 and 4 pass, which is the shape a two-way arm
needs: the change admits the work it must not refuse and refuses the silence it must not admit.
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
fails = 0


def arm(name, ok, detail=''):
    global fails
    print(('OK %s' % name) if ok else ('FAIL %s: %s' % (name, detail)))
    if not ok:
        fails += 1


def run_card(spec, task=''):
    root = tempfile.mkdtemp()
    pdir = os.path.join(root, 'dia-20261229-0900', 'implement-a-probe')
    os.makedirs(os.path.join(pdir, 'files'), exist_ok=True)
    open(os.path.join(pdir, 'SPEC.md'), 'w', encoding='utf-8').write(spec)
    if task:
        open(os.path.join(pdir, 'TASK.md'), 'w', encoding='utf-8').write(task)
    open(os.path.join(pdir, 'files', 'pins.tsv'), 'w', encoding='utf-8').write(
        'source\tshipped_file\tlines\tbytes\tsha256\twhat\n')
    r = subprocess.run([sys.executable, os.path.join(HERE, 'check-card-shape.py'), pdir],
                       capture_output=True, text=True)
    out = r.stdout + r.stderr
    shutil.rmtree(root, ignore_errors=True)
    return out


TAIL = ('\nExecutable acceptance: `bash run.sh` measures the tree and the ledger row records the patch it lands.\n')

out = run_card('Base: bridge 0a230557\n\nTarget tree: goreda/bridge main.\n' + TAIL,
               'delivers: patch from the lab - the change and its proof file\n')
arm('1 a bridge card carrying `delivers:` is measured by the branch, not refused for the product lines',
    'CARD_SHAPE_BRIDGE_PLACEMENT' in out and '35 bridge card names no placement' not in out, out[-300:])

out = run_card('Base: bridge 0a230557\n\nTarget tree: goreda/bridge main.\nIt changes tools/check-bridge-privacy.py '
               'and docs/bridge/PRIVACY-CERTIFICATES.tsv.\n' + TAIL)
arm('2 a bridge card naming bridge paths is measured the same way',
    'CARD_SHAPE_BRIDGE_PLACEMENT' in out and '35 bridge card names no placement' not in out, out[-300:])

out = run_card('Base: bridge 0a230557\n\nTarget tree: goreda/bridge main.\nIt changes something.\n' + TAIL)
arm('3 a bridge card naming neither a path nor a delivery is still refused, and the refusal says what it wanted',
    '35 bridge card names no placement' in out, out[-300:])

out = run_card('Base: gor 0a230557\n\nTarget tree: goreda/gorav main.\n' + TAIL)
arm('4 a product card with no three lines is still refused in the product form',
    '35 card carries no file:' in out and 'CARD_SHAPE_BRIDGE_PLACEMENT' not in out, out[-300:])

# 5. A BRIDGE CARD WITH NO `Base:` LINE, found by its own statement of the target tree. Two of the eight cards the
#    ledger files under target_tree=bridge carry no base line at all; a branch keyed on the base alone left them in the
#    product form and refused them for lines a bridge card cannot carry.
root = tempfile.mkdtemp()
pdir = os.path.join(root, 'dia-20261229-0900', 'implement-a-probe')
os.makedirs(os.path.join(pdir, 'files'), exist_ok=True)
open(os.path.join(pdir, 'TASK.md'), 'w', encoding='utf-8').write('A desk card: the change is in the bridge itself.\n')
open(os.path.join(pdir, 'SPEC.json'), 'w', encoding='utf-8').write('{"integrator": "desk", "target_tree": "bridge"}\n')
open(os.path.join(pdir, 'files', 'pins.tsv'), 'w', encoding='utf-8').write(
    'source\tshipped_file\tlines\tbytes\tsha256\twhat\n')
r = subprocess.run([sys.executable, os.path.join(HERE, 'check-card-shape.py'), pdir], capture_output=True, text=True)
out = r.stdout + r.stderr
shutil.rmtree(root, ignore_errors=True)
arm('5 a bridge card that names its target tree and no base is found by the branch, and refused for its placement',
    '35 bridge card names no placement' in out, out[-300:])

print('checks=%d fails=%d' % (5, fails))
print('SELFTEST_%s' % ('OK' if not fails else 'FAILED'))
sys.exit(0 if not fails else 1)
