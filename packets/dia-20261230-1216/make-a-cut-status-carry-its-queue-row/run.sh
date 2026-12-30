#!/bin/bash
# A row that says cut and sits on no queue is a card nobody owns. The baseline is a list of ids, not a number: a number
# lets a cleared card hide a new one.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
base="$here/files/unowned-cut-baseline.txt"
cd "$repo" || exit 3
[ -f "$base" ] || { echo "CUT_QUEUE_ROW_NO_BASELINE $base - this run measured nothing and says so"; exit 3; }
python3 - "$base" <<'PY'
import csv,re,sys,pathlib
base=set(pathlib.Path(sys.argv[1]).read_text(encoding='utf-8').split())
rows=list(csv.DictReader(open('docs/DISPATCH.tsv',encoding='utf-8'),delimiter='\t'))
desk=pathlib.Path('QUEUE-DESK.md').read_text(encoding='utf-8')
queued={m.group(1) for m in re.finditer(r'^\|([A-Za-z0-9._-]+)\|', desk, re.M)}
cut=[r['card'] for r in rows if r['status']=='cut']
unowned=[c for c in cut if c not in queued]
new=[c for c in unowned if c not in base]
cleared=[c for c in base if c not in unowned]
for c in unowned: print('CUT_QUEUE_ROW_UNOWNED card=%s' % c)
for c in cleared: print('CUT_QUEUE_ROW_CLEARED card=%s' % c)
print('CUT_QUEUE_ROW cut_rows=%d queued=%d unowned=%d baseline=%d new=%d cleared=%d' % (len(cut),len(queued),len(unowned),len(base),len(new),len(cleared)))
if new:
    print('CUT_QUEUE_ROW_RED new=%d %s - a card says cut and sits on no queue row' % (len(new), ' '.join(new)))
    sys.exit(1)
print('CUT_QUEUE_ROW_OK cut_rows=%d unowned=%d baseline=%d new=0 cleared=%d' % (len(cut),len(unowned),len(base),len(cleared)))
PY
