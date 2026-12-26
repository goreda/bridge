#!/usr/bin/env python3
"""Did a pending card's product files move in a product tree after the card was cut?

Main, 2026-12-26 22:07: "no product commit names this card" is a measure of absence, not a measurement: a change
can land without its commit naming the card. What is measurable is the file. A card's packet names the product
paths it touches, and each path's last change in the product tree is a fact about that path.

  moved-after-cut        at least one of the card's product paths was last changed at or after the cut
  never-moved-after-cut  its paths are in a product tree and every one was last changed before the cut
  unmeasured             counted separately, with the reason, and folded into neither bucket:
                           no product path in the packet
                           the path is in no product tree this box holds
                           the path exists only in the archive copy, which is a single import commit and therefore
                           carries no product history at all (measured 2026-12-26: one commit per archived path)

Usage: tools/card-product-touch.py [--dispatch PATH] [--json]
"""
import datetime
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
WORK = pathlib.Path('/home/sandbox/work')
REPOS = {'gorav': WORK / 'gorav', 'instinct': WORK / 'instinct', 'middots': WORK / 'middots', 'kni': WORK / 'kni'}
ARCHIVE = WORK / 'instinct'
TREE_ALIAS = {'goreda/gorav main': 'gorav', 'gorav': 'gorav', 'instinct': 'instinct', 'goreda/instinct': 'instinct',
              'middots': 'middots', 'kni': 'kni'}
PATHISH = re.compile(r'((?:archive/[\w.-]+/)?(?:Sources|Tests|modules|src|scripts|tests)/[\w./-]+\.\w+)')


def rows(path):
    lines = pathlib.Path(path).read_text(encoding='utf-8').split('\n')
    hdr = lines[0].split('\t')
    return [dict(zip(hdr, l.split('\t'))) for l in lines[1:] if l.strip()]


def packet_for(card):
    for p in sorted((ROOT / 'packets').glob('*/' + card)):
        if p.is_dir():
            return p
    return None


def product_paths(packet):
    out = []
    if packet is None:
        return out
    for name in ('TASK.md', 'SPEC.md', 'README.md'):
        f = packet / name
        if not f.is_file():
            continue
        for m in PATHISH.findall(f.read_text(encoding='utf-8', errors='replace')):
            m = m.strip('./')
            if not m.startswith(('packets/', 'returns/')) and m not in out:
                out.append(m)
    return out


def tree_index(repo):
    p = subprocess.run(['git', '-C', str(repo), 'ls-tree', '-r', '--name-only', 'HEAD'],
                       capture_output=True, text=True)
    return set(p.stdout.split('\n'))


def last_change(repo, path):
    p = subprocess.run(['git', '-C', str(repo), 'log', '-1', '--format=%ct', '--', path],
                       capture_output=True, text=True)
    s = p.stdout.strip()
    return int(s) if s.isdigit() else None


def main(argv):
    path = ROOT / 'docs/DISPATCH.tsv'
    if '--dispatch' in argv:
        path = pathlib.Path(argv[argv.index('--dispatch') + 1])
    index = {name: tree_index(repo) for name, repo in REPOS.items() if (repo / '.git').is_dir()}
    rs = rows(path)
    pend = [r for r in rs if r.get('acceptance') in ('accepted', 'accepted-pending-landing')
            and not (r.get('landing_commit') or '').strip()]
    moved, never, unmeasured = [], [], []
    for r in pend:
        card = (r.get('card') or '').strip()
        tree = TREE_ALIAS.get((r.get('target_tree') or '').strip())
        try:
            cut_ts = int(datetime.datetime.fromisoformat(
                (r.get('dispatched_at') or '').strip().replace('+0300', '+03:00')).timestamp())
        except Exception:
            cut_ts = None
        paths = product_paths(packet_for(card))
        if not paths:
            unmeasured.append((card, 'no product path in the packet'))
            continue
        if cut_ts is None:
            unmeasured.append((card, 'no cut date on the row'))
            continue
        plain = [p for p in paths if not p.startswith('archive/')]
        archived = [p for p in paths if p.startswith('archive/')]
        found = []
        for p in plain:
            for name in ([tree] if tree else []) + [n for n in index if n != tree]:
                if p in index.get(name, ()):
                    found.append((name, p))
                    break
        if not found:
            if archived:
                unmeasured.append((card, 'its paths exist only in the archive copy, which is one import commit '
                                         'and carries no product history'))
            else:
                unmeasured.append((card, 'its product paths are in no tree this box holds'))
            continue
        hit = [(n, p, last_change(REPOS[n], p)) for n, p in found]
        after = [(n, p) for n, p, t in hit if t is not None and t >= cut_ts]
        if after:
            moved.append((card, '%s %s' % (after[0][0], after[0][1])))
        else:
            never.append((card, '%s %s' % (hit[0][0], hit[0][1])))
    if '--json' in argv:
        print(json.dumps({'rows': len(pend), 'moved_after_cut': len(moved), 'never_moved_after_cut': len(never),
                          'unmeasured': len(unmeasured)}, indent=1))
        return 0
    for c, p in moved:
        print('CARD_TOUCHED_AFTER_CUT %s %s' % (c, p))
    for c, p in never:
        print('CARD_UNTOUCHED_AFTER_CUT %s %s' % (c, p))
    for c, why in unmeasured:
        print('CARD_TOUCH_UNMEASURED %s (%s)' % (c, why))
    print('CARD_PRODUCT_TOUCH rows=%d moved_after_cut=%d never_moved_after_cut=%d unmeasured=%d'
          % (len(pend), len(moved), len(never), len(unmeasured)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
