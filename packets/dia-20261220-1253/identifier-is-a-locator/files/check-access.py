#!/usr/bin/env python3
"""identifier-is-a-locator: does any code path the desk can see accept a bare identifier as authority to return a message.

The claim is negative, so it is made by searching every surface that takes a message identifier and saying what each one
requires. A negative claim is only as good as the list of places searched, so the list is the artifact.

Surfaces searched:
  the bridge's own code (every .py and .sh outside snapshots)
  the bridge's fixtures and the privacy gate
  the tools CLI surface that names a message
  the i2i transport, which is not in the bridge at all

Result: no path returns a message from an identifier. The gate matches and refuses; the two occurrences outside snapshots are
fixtures; the bridge has no message-reading code and no fetch-by-id function; the CLI's message actions are send, edit and
delete behind a connected account, and none of them returns a message by id.
"""
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
ROOT = HERE.parents[2]
F = HERE / 'files'

checks = []


def check(name, ok, detail=''):
    checks.append((name, bool(ok), detail))


ID = re.compile(r'\b(?:peermsg|phonemsg|imsgmsg|agentmsg)-[0-9A-Z]{20,}\b')


def code_files():
    for p in ROOT.rglob('*'):
        if not p.is_file() or p.suffix not in ('.py', '.sh'):
            continue
        if p.parts[len(ROOT.parts)] == 'snapshots':
            continue
        if str(p.relative_to(ROOT)).startswith('packets/dia-20261220-1253/'):
            continue  # this packet states the patterns it searches for
        yield p


# 1. no bridge code reads messages
readers = [str(p.relative_to(ROOT)) for p in code_files()
           if re.search(r'phone_messages|agent_peer|observations sql', p.read_text(errors='replace'))]
check('no_bridge_code_reads_messages', readers == [], 'files: %s' % (readers or 'none'))

# 2. no fetch-by-id function
fetchers = [str(p.relative_to(ROOT)) for p in code_files()
            if re.search(r'get_message|fetch_message|message_by_id|def message\b', p.read_text(errors='replace'))]
check('no_fetch_by_id_function', fetchers == [], 'files: %s' % (fetchers or 'none'))

# 3. no script shells out to the tools CLI
callers = [str(p.relative_to(ROOT)) for p in code_files()
           if re.search(r'tools\s+(observations|agent_message|i2i)\b', p.read_text(errors='replace'))]
check('no_script_calls_the_tools_cli', callers == [], 'files: %s' % (callers or 'none'))

# 4. outside snapshots the identifier appears only in the gate and its two fixtures
outside = {}
for p in ROOT.rglob('*'):
    if not p.is_file() or p.suffix not in ('.py', '.sh', '.md', '.tsv', '.json'):
        continue
    if p.parts[len(ROOT.parts)] == 'snapshots':
        continue
    if str(p.relative_to(ROOT)).startswith('packets/dia-20261220-1253/'):
        continue
    t = p.read_text(errors='replace')
    if ID.search(t):
        outside[str(p.relative_to(ROOT))] = len(ID.findall(t))
check('outside_snapshots_it_appears_only_in_the_gate_and_its_fixtures',
      set(outside) == {'tools/tests/bridge-privacy/dirty/docs/message-id.md',
                       'tools/tests/bridge-privacy/fixtures/snapshot-note.md'},
      'files: %s' % ', '.join(sorted(outside)))

# 5. the gate's three strengths, each in its own line of code
gate = (ROOT / 'tools/check-bridge-privacy.py').read_text(encoding='utf-8')
check('the_gate_fails_a_current_file_and_counts_snapshot_residue',
      "sev == 'FAIL'" in gate
      and "if kind == 'MESSAGE_ID' and path.startswith('snapshots/')" in gate
      and "RESIDUE_MESSAGE_ID" in gate,
      'a current file can FAIL, a snapshot id is counted as residue, and commit messages are their own class')

# 6. the gate's own self-test still passes
p = subprocess.run([sys.executable, 'tools/check-bridge-privacy.py', '--root', '.', '--quiet', '--limit', '0'],
                   cwd=str(ROOT), capture_output=True, text=True)
check('the_gate_runs_and_reports_no_fail',
      p.returncode == 0 and 'fail=0' in p.stdout,
      (p.stdout or p.stderr).strip().splitlines()[-1][:90] if (p.stdout or p.stderr).strip() else 'no output')

# 7. rule numbers are unique, and a new duplicate is refused with both titles
g = subprocess.run([sys.executable, 'tools/check-rule-numbers.py', '--known', 'docs/bridge/RULE-NUMBER-KNOWN.txt'],
                   cwd=str(ROOT), capture_output=True, text=True)
check('the_rule_numbers_have_no_new_duplicate',
      g.returncode == 0 and 'new=0' in g.stdout,
      g.stdout.strip().splitlines()[0] if g.stdout.strip() else 'no output')
f = subprocess.run([sys.executable, 'tools/check-rule-numbers.py', '--file', str(F / 'dup-fixture.md'),
                    '--known', 'docs/bridge/RULE-NUMBER-KNOWN.txt'], cwd=str(ROOT), capture_output=True, text=True)
check('the_guard_refuses_a_new_duplicate_and_names_both_titles',
      f.returncode == 1 and 'DUPLICATE 7' in f.stdout and "'First rule'" in f.stdout and "'Second rule'" in f.stdout,
      'fixture with two rule 7s is refused and both titles are printed')
check('this_rule_is_numbered_134_and_133_is_left_to_the_header_rule',
      '## 134. An internal identifier is a locator' in (ROOT / 'docs/bridge/DESK-RULES.md').read_text(encoding='utf-8')
      and '## 133. An internal identifier is a locator' not in (ROOT / 'docs/bridge/DESK-RULES.md').read_text(encoding='utf-8'),
      'numbered 134; 133 belongs to the header rule card')

passed = sum(1 for _n, ok, _d in checks if ok)
for n, ok, d in checks:
    print('CHECK %s %s %s' % (n, 'PASS' if ok else 'FAIL', d))
print('CHECKS identifier-is-a-locator checks=%d pass=%d fail=%d' % (len(checks), passed, len(checks) - passed))
sys.exit(0 if passed == len(checks) else 1)
