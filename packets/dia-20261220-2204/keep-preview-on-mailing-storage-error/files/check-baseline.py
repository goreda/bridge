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
    # The slice's real name is a product coordinate and lives on the private channel, so the path in this row is a
    # placeholder and it resolves nowhere. That is a missing input, not a clean judgement: the check could not read
    # what it needs to read, so it says NOT_RUN and exits 3 (rule 43 - a check may not print NOT_RUN and exit 0).
    print('BASELINE_PINS_NOT_RUN missing input: the pin path in files/pins.tsv resolves at no commit '
          '(product file name withheld, it travels on the private channel); the slice bytes and the anchors were '
          'not verified')
    sys.exit(3)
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
sys.exit(0)
