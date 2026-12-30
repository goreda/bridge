#!/usr/bin/env python3
"""Two arms, and the second one is the reason this file exists.

Arm 1: a real header is read as the header and the data row under it is yielded.
Arm 2: a data row whose prose contains the word "states" is NOT the header - the bug of 2026-12-30, when the
substring test `'card' in l and 'state' in l` read "the return states which of the 14 hunks are present" as a
header, shifted the whole table, and printed pending=0 while the queue held two rows.
"""
import importlib.util, pathlib, tempfile, sys

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('qs', str(HERE / 'queue-state.py'))
qs = importlib.util.module_from_spec(spec); spec.loader.exec_module(qs)

TABLE = """prose before the table, no pipes here

| card | claiming seat | cut | packet | landing assertion | state |
| --- | --- | --- | --- | --- | --- |
|a-card-that-is-cut|desk|2026-12-30 15:20 +03|packets/x/a-card-that-is-cut|`assert test x`|the return states which of the hunks are present; cut, not landed|
|another-card|desk|2026-12-30 08:45 +03|packets/y/another-card|`assert test y`|cut, not landed|
"""

fails = []
def check(name, cond):
    print(('PASS ' if cond else 'FAIL ') + name)
    if not cond: fails.append(name)

with tempfile.NamedTemporaryFile('w', suffix='.md', delete=False) as f:
    f.write(TABLE); path = pathlib.Path(f.name)
qs.QUEUE = path
rs = list(qs.rows())

check('arm 1: both data rows are read', len(rs) == 2)
check('arm 1: the header cells are the column names',
      rs and list(rs[0].keys()) == ['card','claiming seat','cut','packet','landing assertion','state'])
check('arm 2: the row whose prose says "states" is a data row, not the header',
      rs and rs[0].get('card') == 'a-card-that-is-cut')
check('arm 2: its state cell is the state, not a column name',
      rs and rs[0].get('state', '').startswith('the return states which of the hunks'))
check('both rows are pending by the not-landed rule',
      sum(1 for r in rs if 'not landed' in r.get('state','')) == 2)

path.unlink()
print('QUEUE_STATE_HEADER_TEST %s arms=%d' % ('PASS' if not fails else 'FAIL', 5))
sys.exit(1 if fails else 0)
