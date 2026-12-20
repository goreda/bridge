#!/usr/bin/env python3
"""middots-ack-reset-on-change: an acknowledgement survives only while the record's content is unchanged.

The failure this guards is in the safe direction: if a stale ack survived a content change, the owner's status would
report nothing unacknowledged and the changed text would never re-announce - a lost edit that looks like a quiet store.
"""
import sys
from pathlib import Path

host = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / 'sync.js'
if not host.is_file():
    print('REFUSED no sync.js at %s' % host)
    print('CHECKS middots-ack-reset-on-change checks=1 pass=0 fail=1')
    sys.exit(1)
lines = host.read_text(encoding='utf-8', errors='replace').splitlines()
n = len(lines)
fails = 0
checks = 0


def at(i):
    return lines[i - 1] if 1 <= i <= n else ''


def hits(needle):
    return [i + 1 for i, l in enumerate(lines) if needle in l]


def check(name, ok, detail=''):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print('CHECK %s %s%s' % (name, 'PASS' if ok else 'FAIL', (' ' + detail) if detail else ''))


check('put_preserves_the_ack_only_for_unchanged_content',
      'prev.scope === scope' in at(102) and 'contentHash(prev) === contentHash(rec)' in at(102)
      and '? (prev.ack ?? null) : null' in at(102),
      'sync.js:102 needs both the scope test and the content-hash test before it keeps an ack')

check('put_clears_the_ack_otherwise',
      at(102).rstrip().endswith('// changed content re-announces') and ': null;' in at(102),
      'sync.js:102 the false arm is null, so changed content re-announces')

check('ack_is_written_on_exactly_one_line',
      hits('rec.ack =') == [102] and hits('ack: h') == [165] and 'ack: r.ack ?? null' in at(153),
      'assignments=%s ack writes=%s; sync.js:153 echoes the ack and sync.js:154 counts it, neither writes one'
      % (hits('rec.ack ='), hits('ack: h')))

check('status_counts_unacknowledged_by_the_current_hash',
      '(r.ack ?? null) !== contentHash(r)' in at(154),
      'sync.js:154 the status reader compares the stored ack with the current content hash')

check('acknowledge_writes_the_current_hash',
      at(164).strip() == 'const h = contentHash(r);' and 'ack: h' in at(165),
      'sync.js:164 and sync.js:165 write the hash of the record as it stands')

check('acknowledge_writes_only_when_it_differs',
      'if ((r.ack ?? null) !== h)' in at(165),
      'sync.js:165 is the same predicate as sync.js:154, with h bound to contentHash(r)')

check('both_readers_use_one_predicate',
      '(r.ack ?? null) !== ' in at(154) and '(r.ack ?? null) !== h' in at(165),
      'status and acknowledge cannot disagree about what counts as unacknowledged')

print('CHECKS middots-ack-reset-on-change checks=%d pass=%d fail=%d' % (checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
