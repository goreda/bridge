#!/usr/bin/env python3
"""LiveCaption.swift declares four types and none of them is named LiveCaption.

The structure gate's F1 rule asks a file to declare its namesake type. This reads the unit and the gate's own verdict
on it, and says both out loud: which types the file declares, and what the gate reports.
"""
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
SRC = HERE / 'units/Subtitles/LiveCaption.swift'
TYPE_RE = re.compile(r'^(?:final\s+)?(?:public\s+|internal\s+|private\s+|fileprivate\s+)?(struct|class|enum|actor)\s+([A-Za-z_][A-Za-z0-9_]*)', re.M)

checks = []
def check(name, ok, detail=''):
    checks.append((name, ok, detail))

text = SRC.read_text(encoding='utf-8')
types = TYPE_RE.findall(text)
names = [n for _k, n in types]
check('unit_declares_four_types', len(types) == 4, 'declares %d: %s' % (len(types), ', '.join(names)))
check('no_type_named_livecaption', 'LiveCaption' not in names,
      'types are %s; none is named LiveCaption' % ', '.join(names))

tmp = tempfile.mkdtemp()
try:
    root = Path(tmp) / 'tree'
    (root / 'Sources/gor/Subtitles').mkdir(parents=True)
    (root / 'docs').mkdir(parents=True)
    shutil.copyfile(SRC, root / 'Sources/gor/Subtitles/LiveCaption.swift')
    shutil.copyfile(HERE / 'docs/STATIONS.tsv', root / 'docs/STATIONS.tsv')
    sel = Path(tmp) / 'sel.txt'
    sel.write_text('Sources/gor/Subtitles/LiveCaption.swift\n')
    out = subprocess.run(['sh', str(HERE / 'check-structure.sh'), '--changed-files', str(sel), str(root)],
                         capture_output=True, text=True).stdout
    f1 = [l for l in out.splitlines() if 'VIOLATION F1' in l]
    check('gate_reports_f1', len(f1) == 1, f1[0].split('VIOLATION ')[1][:100] if f1 else 'no F1 line')
    check('gate_reports_no_header_violation', not [l for l in out.splitlines() if 'VIOLATION header' in l],
          'the 4-line header itself is valid')
finally:
    shutil.rmtree(tmp, ignore_errors=True)

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS livecaption-namesake checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
