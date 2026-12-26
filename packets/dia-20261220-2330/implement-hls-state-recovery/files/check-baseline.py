import csv, hashlib, os, subprocess, sys

def rows(p):
    with open(p, newline='') as f: return list(csv.DictReader(f, delimiter='\t'))
def digest(b): return hashlib.sha256(b).hexdigest()
repo = os.environ.get('BRIDGE_REPO', '.')
pins = rows('files/pins.tsv')
if not pins: sys.exit('PIN_NO_PINS')
reds = {}
if os.path.exists('files/redactions.tsv'):
    for r in rows('files/redactions.tsv'):
        reds.setdefault(r['path'], {})[int(r['line'])] = r
src = {}
for p in pins:
    b = subprocess.check_output(['git','-C',repo,'show',p['commit']+':'+p['path']])
    if len(b) != int(p['bytes']) or digest(b) != p['sha256']:
        sys.exit('PIN_BASELINE_MISMATCH '+p['path'])
    src[p['path']] = b
    state = p.get('copy_state','EXACT')
    if state == 'NOT_CARRIED':
        # 2026-12-26: a copy of a product file is product source, so the packet may not carry one. The row keeps the
        # bytes it pins and says it carries none; the state prints in the OK line, so a reader sees which rows are
        # pinned without a copy instead of reading an absence as a pass.
        if p['copy'].strip() not in ('-', '') or os.path.exists(p['copy']):
            sys.exit('NOT_CARRIED_BUT_PRESENT '+p['copy'])
    elif state == 'EXACT':
        copy = open(p['copy'],'rb').read()
        if copy != b: sys.exit('PIN_COPY_MISMATCH '+p['copy'])
    elif state == 'REDACTED':
        copy = open(p['copy'],'rb').read()
        sl, cl = b.splitlines(keepends=True), copy.splitlines(keepends=True)
        if len(sl) != len(cl): sys.exit('REDACT_LINE_COUNT_MISMATCH '+p['copy'])
        for i,(x,y) in enumerate(zip(sl,cl),1):
            if x != y and i not in reds.get(p['path'],{}):
                sys.exit('REDACT_UNLISTED_DIFF %s:%d' % (p['path'], i))
        for n,r in reds.get(p['path'],{}).items():
            if digest(sl[n-1]) != r['source_sha256'] or digest(cl[n-1]) != r['packet_sha256']:
                sys.exit('REDACT_LINE_MISMATCH %d' % n)
    else:
        sys.exit('PIN_COPY_STATE_UNKNOWN '+state)
desk = []
if os.path.exists('files/desk-sources.tsv'):
    for d in rows('files/desk-sources.tsv'):
        b = open(d['copy'],'rb').read()
        if len(b) != int(d['bytes']) or digest(b) != d['sha256']:
            sys.exit('DESK_SOURCE_MISMATCH '+d['copy'])
        src[d['path']] = b
        desk.append(d)
a = rows('files/anchors.tsv')
if not a: sys.exit('PIN_NO_ANCHORS')
for r in a:
    lines = src[r['path']].splitlines(keepends=True)
    i = int(r['line']) - int(r['first_line'])
    if not 0 <= i < len(lines) or digest(lines[i]) != r['sha256']:
        sys.exit('PIN_LINE_MISMATCH '+r['path']+':'+r['line'])
print('BASELINE_PINS_OK anchors=%d pins=%d desk=%d copy=%s product=NOT_RUN' % (len(a), len(pins), len(desk), pins[0].get('copy_state','EXACT')))
