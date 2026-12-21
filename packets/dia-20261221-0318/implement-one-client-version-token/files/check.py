#!/usr/bin/env python3
"""implement-one-client-version-token: the gap the implementation must close."""
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
TOK = re.compile(r"\?v=([0-9a-zA-Z._-]+)")
PATH = re.compile(r"'\./([A-Za-z0-9._-]+\.js)\?v=")
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
def rows(name, first):
    first = int((root / ('first_line-' + name)).read_text().strip())
    return [(first + i, ln) for i, ln in enumerate((root / name).read_text(encoding='utf-8').split('\n'))]
def census(names):
    out = []
    for name in names:
        first = int((root / ('first_line-' + name)).read_text().strip())
        for n, ln in rows(name, first):
            for m in PATH.finditer(ln):
                t = TOK.search(ln[m.start():])
                out.append((name, n, m.group(1), t.group(1) if t else ''))
    return out
app_block = census(['app.js'])
app_tail = census(['app-tail.js'])
sync_rows = census(['sync.js'])
allrows = app_block + app_tail + sync_rows
check('app-import-block-specifiers', len(app_block) == 43, 'lines 1-71: %d' % len(app_block))
check('app-tail-specifiers', len(app_tail) == 2 and [r[1] for r in app_tail] == [1357, 1365], 'lines %r' % [r[1] for r in app_tail])
check('sync-specifiers', len(sync_rows) == 7, 'lines 1-7: %d' % len(sync_rows))
check('older-token-count', sum(1 for r in allrows if r[3] == '20261219-dispatch-subreason-r1') == 50, '%d' % sum(1 for r in allrows if r[3] == '20261219-dispatch-subreason-r1'))
newer_rows = [r for r in allrows if r[3] == '20261220-prose-conflict-r1']
check('newer-token-count', len(newer_rows) == 2, '%d' % len(newer_rows))
check('newer-token-sits-on-two-lines', [(r[0], r[1]) for r in newer_rows] == [('app.js', 12), ('sync.js', 7)], '%r' % [(r[0], r[1]) for r in newer_rows])
paths = {}
for r in allrows:
    paths.setdefault(r[2], []).append(r)
check('distinct-paths', len(paths) == 49 and len(allrows) == 52, '%d paths over %d specifiers' % (len(paths), len(allrows)))
dups = {p: v for p, v in paths.items() if len(v) > 1}
check('duplicated-modules-share-a-token', len(dups) == 3 and all(len({x[3] for x in v}) == 1 for v in dups.values()), '%r' % {p: [x[3] for x in v] for p, v in dups.items()})
check('every-specifier-carries-a-token', all(r[3] for r in allrows), 'empty token on %r' % [r for r in allrows if not r[3]])
sys.exit(1 if fails else 0)
