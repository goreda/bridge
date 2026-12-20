#!/usr/bin/env python3
"""align-the-conflict-banner-token: the gap the change must close."""
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'app.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
imports = [l for l in T if l.strip().startswith('import ')]
tokens = [m for l in imports for m in re.findall(r'\?v=([A-Za-z0-9-]+)', l)]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('banner-import-at-12', line(12) == "import { mountConflictBanner } from './conflict-banner.js?v=20261220-prose-conflict-r1';", 'line 12: %r' % line(12))
check('twenty-two-page-token-imports', tokens.count('20261219-dispatch-subreason-r1') == 22, 'page token=%d' % tokens.count('20261219-dispatch-subreason-r1'))
check('one-newer-token-import', tokens.count('20261220-prose-conflict-r1') == 1, 'newer token=%d' % tokens.count('20261220-prose-conflict-r1'))
check('twenty-three-static-imports', len(imports) == 23, 'imports=%d' % len(imports))
check('two-tokens-only', sorted(set(tokens)) == ['20261219-dispatch-subreason-r1', '20261220-prose-conflict-r1'], 'tokens=%r' % sorted(set(tokens)))
sys.exit(1 if fails else 0)
