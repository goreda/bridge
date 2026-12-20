#!/usr/bin/env python3
"""middots-base-ancestor-guard: a merge never uses another login's ancestor.

The base record is the last copy known to match the service, so it is the ancestor a merge runs against. If a login
could read the previous login's ancestor, the merge would treat a stale common ancestor as common and drop one side of a
clash without telling anyone. The guard is the stamp and the comparison, not a hash.
"""
import sys
from pathlib import Path

host = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / 'sync.js'
if not host.is_file():
    print('REFUSED no sync.js at %s' % host)
    print('CHECKS middots-base-ancestor-guard checks=1 pass=0 fail=1')
    sys.exit(1)
lines = host.read_text(encoding='utf-8', errors='replace').splitlines()
n = len(lines)
fails = 0
checks = 0


def at(i):
    return lines[i - 1] if 1 <= i <= n else ''


def check(name, ok, detail=''):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print('CHECK %s %s%s' % (name, 'PASS' if ok else 'FAIL', (' ' + detail) if detail else ''))


check('scope_is_read_from_the_base_scope_key',
      at(181).strip() == "const scope = () => read(BASE_SCOPE_KEY);",
      'sync.js:181 the stamp is a per-login value read from its own key')

check('state_ready_requires_a_scope',
      '!!scope()' in at(182),
      'sync.js:182 a token alone is not a ready state')

check('set_base_stamps_the_current_scope',
      '{scope: scope(), state}' in at(333),
      'sync.js:333 the record carries the scope it was written under')

check('get_base_refuses_before_it_reads',
      at(340).strip() == 'if (!stateReady()) return null;' and 'read(BASE_KEY)' in at(342),
      'sync.js:340 the refusal is the first statement, the read comes at sync.js:342')

check('get_base_requires_the_saved_scope_to_match',
      'saved.scope === scope()' in at(344),
      'sync.js:344 a record stamped under another login is not an ancestor here')

check('get_base_also_requires_a_non_empty_scope',
      '&& scope()' in at(344),
      'sync.js:344 an empty scope matches nothing, so a cleared login cannot match a cleared stamp')

check('the_false_arm_is_null_not_the_saved_state',
      at(344).rstrip().endswith(': null;'),
      'sync.js:344 the refusal returns null, so the caller falls back to a full merge')

check('a_new_login_gets_a_new_scope_and_leave_clears_it',
      'crypto.randomUUID()' in at(201) and at(325).strip() == "write(BASE_SCOPE_KEY, '');",
      'sync.js:201 and sync.js:325 the stamp does not survive a login boundary')

print('CHECKS middots-base-ancestor-guard checks=%d pass=%d fail=%d' % (checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
