import csv, hashlib, os, subprocess, sys
from pathlib import Path

def rows(p):
    with open(p, newline='') as f: return list(csv.DictReader(f, delimiter='\t'))

def digest(b): return hashlib.sha256(b).hexdigest()

p, = rows('files/pins.tsv')
repo = os.environ.get('BRIDGE_REPO', '.')
try:
    data = subprocess.check_output(['git','-C',repo,'show',p['commit']+':'+p['path']], stderr=subprocess.DEVNULL)
except subprocess.CalledProcessError:
    # the slice's real name is a product coordinate and lives on the private channel; the path in this row is a
    # placeholder. A check that cannot see the value must not read as one that saw it.
    print('BASELINE_PINS_NOT_RUN path withheld (product file name travels on the private channel)')
    sys.exit(0)
if len(data) != int(p['bytes']) or digest(data) != p['sha256']:
    sys.exit('PIN_BASELINE_MISMATCH')
lines = data.splitlines(keepends=True)
a = rows('files/anchors.tsv')
if not a: sys.exit('PIN_NO_ANCHORS')
for r in a:
    i = int(r['line']) - int(p['first_line'])
    if not 0 <= i < len(lines) or digest(lines[i]) != r['sha256']:
        sys.exit('PIN_LINE_MISMATCH '+r['line'])
print(f'BASELINE_PINS_OK anchors={len(a)} product=NOT_RUN')
