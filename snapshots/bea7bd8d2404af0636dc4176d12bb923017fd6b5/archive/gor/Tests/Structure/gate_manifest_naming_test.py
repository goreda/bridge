#!/usr/bin/env python3
"""The test-gate naming rule, pinned narrowly and in both directions.

tools/test_gate_manifest.py decides which files count as test files. On 2026-12-19 the rule was
widened to accept *-test.py so that Tests/SubtitleSelection/selection-rule-test.py would count, and
that widening was measured and withdrawn: it named 76 files of which exactly one (threed-split-
helper-test.py, build.sh:1890) is invoked, and 75 are invoked by nothing. A count that names files no
gate runs is coverage the gate does not have. The narrow rule stands, and the suite that started it
is gated through its suite.entry instead - which is the mechanism this repository already has.

What this pins:
  * the four accepted shapes are test names;
  * *-test.py is NOT one of them - the hyphen is a file name, not a test marker - and that is
    asserted here rather than left to a comment;
  * a suite with no matching test file still gets its runner from suite.entry, so the suite can be
    gated without its file being miscounted;
  * a path that does not exist is named nowhere, however it is spelled.

    python3 Tests/Structure/gate_manifest_naming_test.py
"""
import importlib.util
import sys
from pathlib import Path

HERE = Path(__file__).resolve()
ROOT = HERE.parents[2]
TOOL = ROOT / 'tools' / 'test_gate_manifest.py'

spec = importlib.util.spec_from_file_location('test_gate_manifest', TOOL)
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)

passed = failed = 0


def check(name, ok, detail=''):
    global passed, failed
    if ok:
        passed += 1
        print('PASS %s' % name)
    else:
        failed += 1
        print('FAIL %s %s' % (name, detail))


accepted = [
    ('foo_test.py', 'underscore suffix'),
    ('test_foo.py', 'underscore prefix'),
    ('cue_test.swift', 'swift suffix'),
    ('CueTests.swift', 'swift suite suffix'),
]
for name, why in accepted:
    check('counted: %s (%s)' % (name, why), tool.is_test(name))

rejected = [
    ('selection-rule-test.py', 'hyphen is not a test marker in this repository, which is why the desk re-cut the delivery as selection_rule_test.py'),
    ('selection-rule.txt', 'not python'),
    ('selection-rule-test.js', 'python suffix required'),
    ('selection-rule.py', 'no test marker'),
    ('tests.py', 'a plural noun is not a test marker'),
]
for name, why in rejected:
    check('not counted: %s (%s)' % (name, why), not tool.is_test(name))

# The suite that started this: its file is not a counted test, its runner comes from suite.entry,
# and the manifest row names that runner.
suite = ROOT / 'Tests' / 'SubtitleSelection'
real = suite / 'selection_rule_test.py'
entry = suite / 'suite.entry'
absent = suite / 'does-not-exist-test.py'
check('the suite file exists', real.is_file(), str(real))
check('the suite entry exists', entry.is_file(), str(entry))
check('the entry names the runner', entry.read_text().strip() == 'selection_rule_test.py', entry.read_text().strip())
check('the runner file is the one the entry names', (suite / entry.read_text().strip()).is_file())
check('the runner is counted as a test by its name', tool.is_test(real.name))
check('the absent file does not exist', not absent.exists())

manifest = ROOT / tool.MANIFEST
rows = [line.split('\t') for line in manifest.read_text().split('\n')[1:] if line.strip()]
named_rows = [r for r in rows if r and r[0] == 'SubtitleSelection']
check('SubtitleSelection has a manifest row', len(named_rows) == 1, str(named_rows))
if named_rows:
    row = named_rows[0]
    check('its row names the runner from suite.entry', row[3] == 'Tests/SubtitleSelection/selection_rule_test.py', row[3])
    check('its row counts one test file by name', row[2] == '1', row[2])
    check('its row is a verdict, because build.sh runs it', row[1] == 'VERDICT', row[1])
check('no row names the absent file', not any('does-not-exist-test.py' in r[3] for r in rows if r))

print('ALL_CHECKS_PASS n=%d' % passed if not failed else 'CHECKS_FAILED n=%d' % failed)
sys.exit(0 if not failed else 1)
