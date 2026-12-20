#!/usr/bin/env python3
"""What the directory named LATEST holds, and what sits beside it.

The name promises the newest tree. This reads the published snapshot table and says, in numbers, which product commit
LATEST carries, when it last changed on the bridge, and how many snapshots carry a later change and a different source
commit. It does not decide whether that is a bug or a policy; it measures the gap.
"""
import sys
from pathlib import Path

rows = [l.rstrip('\n').split('\t') for l in (Path(sys.argv[1]) / 'files/snapshots.tsv').read_text(encoding='utf-8').splitlines() if l.strip()]
hdr, body = rows[0], rows[1:]
assert hdr == ['name', 'source_commit', 'last_change', 'last_change_at', 'file_count'], hdr
by = {r[0]: r for r in body}
latest = by.get('LATEST')
checks = []
def check(name, ok, detail=''):
    checks.append((name, ok, detail))

check('latest_row_present', latest is not None, 'LATEST is in the published table')
if latest:
    name, src, ch, when, nfiles = latest
    check('latest_carries_2ddfc14e', src.startswith('2ddfc14e'),
          'LATEST source_commit is %s' % src[:12])
    check('latest_last_changed_2026_11_28', when.startswith('2026-11-28'),
          'LATEST last changed on the bridge at %s' % when)
    later = [r for r in body if r[0] != 'LATEST' and r[3] > when and r[1] and r[1] != src]
    check('later_snapshots_exist', len(later) >= 2,
          '%d snapshots carry a later change and a different source commit' % len(later))
    newest = max((r for r in body if r[3]), key=lambda r: r[3])
    check('latest_is_not_the_newest_row', newest[0] != 'LATEST',
          'the newest row is %s at %s' % (newest[0], newest[3]))
    print('LATEST source=%s changed=%s files=%s | later_snapshots=%d | newest=%s %s'
          % (src[:12], when, nfiles, len(later), newest[0][:12], newest[3]))
    for r in later[:6]:
        print('  later: %-44s %s %s' % (r[0][:44], r[1][:12], r[3]))
passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS latest-snapshot-stale checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
