#!/usr/bin/env python3
# middots-recovery-scope: what the named sync.js lines show about the record scope, and nothing beyond them.
import sys
from pathlib import Path

tree = Path(sys.argv[1])
f = tree / 'sync.js'
lines = f.read_text(encoding='utf-8', errors='replace').splitlines()
def at(n): return lines[n - 1] if 1 <= n <= len(lines) else ''

checks = []
def check(name, ok, detail=''):
    checks.append((name, ok, detail))

# 1. the scope is a hash of a prefixed token, and it is null when there is no token
check('scope_is_a_hash',
      "crypto.subtle.digest('SHA-256'" in at(74) and "'middots-recovery-scope:' + t" in at(74)
      and 'if (!t) return null;' in at(71),
      ':74 hashes the prefixed token; :71 returns null without one')

# 2. a write with no scope is refused before anything is stored, and the scope is stamped on the record
check('write_refuses_unscoped',
      'const scope = await profileScope();' in at(98)
      and 'if (!scope) return;' in at(99)
      and 'rec.scope = scope;' in at(100),
      ':98-100 read the scope, refuse without it, then stamp it')

# 3. every read path filters by scope: confirm, status, acknowledge
check('confirm_filters_by_scope', 'if (!scope || r.scope !== scope) continue;' in at(126),
      ':126 skips a record whose scope is not this profile')
check('status_filters_by_scope', '.filter(r => scope && r.scope === scope)' in at(150),
      ':150 shows only this profile\'s records')
check('ack_filters_by_scope', 'if (r.scope !== scope) continue;' in at(163),
      ':163 skips a foreign record when acknowledging')

# 4. the raw token never reaches a record: the record fields are pieceId, title, lines, at, revBasis
bad = [n for n, l in enumerate(lines, 1) if 'recPut(' in l and 'token' in l]
check('no_raw_token_in_record', not bad, 'no recPut call carries a token (%d found)' % len(bad))

passed = sum(1 for _n, ok, _d in checks if ok)
for name, ok, detail in checks:
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
print('CHECKS middots-recovery-scope checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
