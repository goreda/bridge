#!/usr/bin/env python3
"""Two directions on the rule that cost seven locators today.

The rule: a name inside a path is a locator, not a name. Substituting it leaves a path that names no file, and on
2026-12-28 that is exactly what happened seven times in one file (main, 14:35: a test that passes on new shapes does
not prove it catches the old failure).

Arms, both directions:
  1. RED    the seven shapes as they were produced that day -> the locator gate refuses every one
  2. GREEN  the same paths untouched, with the files really there -> the gate passes
  3. GREEN  the migration tool leaves a name inside a path alone and substitutes the same name in prose
  4. RED    a tool that substituted inside the path produces a path the gate refuses (the old behaviour, kept as a
            fixture so the regression cannot come back quietly)

Synthetic names only: a fixture carrying a real product name would be a second copy of it.
"""
import os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
GATE = os.path.join(HERE, 'check-public-locators.py')
TOOL = os.path.join(HERE, 'migrate-product-names.py')
fails = 0

BROKEN = [
    'packets/dia-20261210-1405/1ns-222/files/base-widget-30',
    'packets/198z/fix-starters/W-a-02-fix/exact-source/widget-03',
    'packets/198z/fix-starters/W-a-03-fix/exact-source/widget-03',
    'packets/dia-20261212-0655/1ns-301/files/WidgetDelivery.widget-36',
    'packets/dia-20261212-0705/1ns-302/files/WidgetAutoLoad.widget-36',
    'packets/dia-20261212-0725/1ns-305/files/REMEMBER-tests.v3-widget-34',
    'packets/dia-20261212-0730/1ns-304v2/files/SAMPLE-tests.widget-39',
]
GOOD = [
    'packets/dia-20261210-1405/1ns-222/files/base-widget.swift',
    'packets/dia-20261212-0655/1ns-301/files/WidgetDelivery.swift',
]


def repo(files):
    d = tempfile.mkdtemp()
    for rel, text in files.items():
        p = os.path.join(d, rel)
        os.makedirs(os.path.dirname(p) or d, exist_ok=True)
        open(p, 'w').write(text)
    subprocess.run(['git', 'init', '-q', d], capture_output=True)
    subprocess.run(['git', '-C', d, 'add', '-A'], capture_output=True)
    return d


def gate(d):
    p = subprocess.run([sys.executable, GATE, d], capture_output=True, text=True,
                       env={k: v for k, v in os.environ.items() if k != 'BRIDGE_GATE_INPUT'})
    return p.returncode, p.stdout


def arm(name, ok):
    global fails
    print(('OK ' if ok else 'FAIL ') + name)
    if not ok:
        fails += 1


# 1. the seven broken shapes, as produced on the day
d = repo({'docs/a.md': '\n'.join(BROKEN) + '\n', 'docs/bridge/PUBLIC-LOCATOR-CEILING.tsv':
          '# fixture\nsurface\toccurrences\tdistinct\n'})
rc, out = gate(d)
named = sum(1 for b in BROKEN if b in out)
arm('the seven broken locators are refused, and each one is named (rc=%d, named=%d)' % (rc, named),
    rc != 0 and named == len(BROKEN))
shutil.rmtree(d, ignore_errors=True)

# 2. the same paths with the files really there
files = {'docs/a.md': '\n'.join(GOOD) + '\n',
         'docs/bridge/PUBLIC-LOCATOR-CEILING.tsv': '# fixture\nsurface\toccurrences\tdistinct\n'}
for g in GOOD:
    files[g] = 'bytes\n'
d = repo(files)
rc, out = gate(d)
arm('the same paths pass when the packet carries the files (rc=%d)' % rc, rc == 0)
shutil.rmtree(d, ignore_errors=True)

# 3. the tool leaves a name inside a path alone and substitutes it in prose
d = repo({'docs/a.md': 'the packet carries packets/x/1/files/base-widget.swift and the prose names widget.swift\n'})
key = os.path.join(d, 'key.tsv')
prod = tempfile.mkdtemp()
os.makedirs(os.path.join(prod, 'Sources'), exist_ok=True)
open(os.path.join(prod, 'Sources', 'widget.swift'), 'w').write('// product\n')
subprocess.run(['git', 'init', '-q', prod], capture_output=True)
subprocess.run(['git', '-C', prod, 'add', '-A'], capture_output=True)
subprocess.run([sys.executable, TOOL, '--file', os.path.join(d, 'docs/a.md'), '--key', key,
                '--product-repo', prod], capture_output=True)
text = open(os.path.join(d, 'docs/a.md')).read()
arm('the tool leaves the path intact and substitutes the prose name',
    'packets/x/1/files/base-widget.swift' in text and 'widget.swift' not in text.split('and the prose')[1])
shutil.rmtree(d, ignore_errors=True)
shutil.rmtree(prod, ignore_errors=True)

# 4. the old behaviour kept as a fixture: a substitution inside the path
d = repo({'docs/a.md': BROKEN[0] + '\n', 'docs/bridge/PUBLIC-LOCATOR-CEILING.tsv':
          '# fixture\nsurface\toccurrences\tdistinct\n'})
rc, out = gate(d)
arm('a path whose name was substituted is refused by the gate (rc=%d)' % rc, rc != 0)
shutil.rmtree(d, ignore_errors=True)

# 5. THE FOUR PARTIAL SHAPES (main, 2026-12-28 14:52). A substitution that changes part of a coordinate leaves text
# that looks resolvable and resolves nowhere - a wrong coordinate, worse than a missing one. Each shape is a fixture:
#   directory-shape   ref-0114/WindowModePlan.swift   the name stays beside the reference
#   extension-shape   SubtitleAutoLoad.ref-0204       the extension became the reference
#   module-shape      Module: ref-0202, one new file X.swift   the module went, the file stayed
#   reverse-shape     cue-output-tests/ref-0210:384    the directory stayed, the file segment became the reference
PARTIAL = {
    'directory-shape': 'ref-0114/WindowModePlan.swift',
    'extension-shape': 'SubtitleAutoLoad.ref-0204',
    'module-shape': 'Module: ref-0202, one new file Widget.swift',
    'reverse-shape': 'cue-output-tests/ref-0210:384-397',
}
# 6. THE WORK THE RULE MUST NOT REFUSE (2026-12-29). `INBOX-IN2TINCT.md:315` was collapsed from
# `archive/gor/ref-0021/Export/MpvSource.swift` to `archive/gor/ref-0021` to satisfy the rule above, which deleted the
# file name from a sentence that counts two pins in that file. The path resolves at gor 7be56b6bb3 (blob 2b545c82,
# 75,523 B, 986 lines), so a whole resolved coordinate is legitimate text and no partial-shape rule may flag it.
WHOLE = {
    'archive-path': 'archive/gor/Sources/gor/Export/MpvSource.swift',
    'product-path': 'Sources/GorAVMacShell/AudioUnitSink.swift:1086',
}
for shape, line in WHOLE.items():
    hit = re.search(r'ref-\d{4}/[A-Za-z0-9_.+-]+\.swift|[A-Za-z0-9_]+\.ref-\d{4}|Module: ref-\d{4}[^\n]*\.swift|'
                    r'[A-Za-z0-9_.+-]+/ref-\d{4}:\d+', line)
    arm('a whole coordinate is not a partial shape (%s)' % shape, not hit)

for shape, line in PARTIAL.items():
    hit = re.search(r'ref-\d{4}/[A-Za-z0-9_.+-]+\.swift|[A-Za-z0-9_]+\.ref-\d{4}|Module: ref-\d{4}[^\n]*\.swift|'
                    r'[A-Za-z0-9_.+-]+/ref-\d{4}:\d+', line)
    arm('the %s is recognised as a partial substitution' % shape, bool(hit))

print('MIGRATE_NAMES_TEST fails=%d' % fails)
print('MIGRATE_NAMES_TEST_RED fails=%d' % fails if fails else 'MIGRATE_NAMES_TEST_OK fails=0')
sys.exit(1 if fails else 0)
