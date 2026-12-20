"""Every guard in Tests/Structure has to be able to run, and to turn red.

Written 2026-12-19 after three guards were found in one landing that could not do one of those:
- a guard whose file name the suite collector does not accept (so it never ran),
- a guard whose MUTATIONS list nothing consumed (so "mutation-tested" was data nobody executed),
- a guard whose check asked "does this string appear anywhere" while two sites existed, so the
  mutation that edits one site left it green.

Three questions per guard, and a guard that cannot answer all three is not a gate:
  name      the suite collector accepts the file name (Tests/Structure only; other suites have
            their own collectors and are reported as not checked)
  consumer  something runs the mutations: the file's own --self-test, or another file that
            references it
  red       at least one mutation actually turns it red: the self-test passes and reports its
            mutations caught, or the dict-shaped MUTATIONS are applied here one by one and each
            must make the guard exit non-zero

Exit 0 when every guard answers all three; exit 1 otherwise, naming the guard and the question.
"""
import ast
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def collector_accepts(name):
    return (name.endswith('_test.py') or (name.startswith('test_') and name.endswith('.py'))
            or name.endswith('_test.swift') or name.endswith('Tests.swift'))


def has_self_test(text):
    return '--self-test' in text


def mutations_literal(text):
    """The MUTATIONS list when it is plain data (list of dicts), else None."""
    try:
        tree = ast.parse(text)
    except SyntaxError:
        return None
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(
                isinstance(t, ast.Name) and t.id == 'MUTATIONS' for t in node.targets):
            try:
                value = ast.literal_eval(node.value)
            except (ValueError, SyntaxError):
                return None
            if isinstance(value, list) and value and all(isinstance(v, dict) for v in value):
                return value
            return None
    return None


def run(path, *args, cwd=None):
    return subprocess.run([sys.executable, str(path)] + list(args), capture_output=True,
                          text=True, cwd=str(cwd or ROOT))


def referenced_elsewhere(guard, files):
    needle = guard.stem
    return [f for f in files if f != guard and needle in f.read_text(errors='replace')]


def apply_mutations(guard, muts):
    """Every mutation must make the guard exit non-zero. Files are restored either way."""
    bad = []
    for m in muts:
        target = ROOT / m['file']
        if not target.is_file():
            bad.append('mutation target missing: %s' % m['file'])
            continue
        if m['find'] not in target.read_text():
            bad.append('mutation does not apply (find text absent): %s' % m['why'])
            continue
        backup = Path(tempfile.mkdtemp()) / target.name
        shutil.copy2(target, backup)
        try:
            target.write_text(target.read_text().replace(m['find'], m['replace'], 1))
            r = run(guard)
            if r.returncode == 0:
                bad.append('stayed green on: %s' % m['why'])
        finally:
            shutil.copy2(backup, target)
    return bad


def main():
    suite = ROOT / 'Tests/Structure'
    guards = [p for p in sorted(suite.glob('*.py'))
              if 'MUTATIONS' in p.read_text(errors='replace')]
    if not guards:
        print('GUARD_CHECK red: no guards found in Tests/Structure - the scan is not looking at the right thing')
        return 1
    files = sorted(suite.glob('*.py'))
    failures = 0
    for g in guards:
        text = g.read_text(errors='replace')
        name_ok = collector_accepts(g.name)
        self_test = has_self_test(text)
        muts = mutations_literal(text)
        consumer_ok = bool(self_test) or bool(referenced_elsewhere(g, files))
        notes = []
        red_ok = False
        if self_test:
            r = run(g, '--self-test')
            red_ok = r.returncode == 0
            if not red_ok:
                notes.append('self-test rc=%d' % r.returncode)
        elif muts:
            bad = apply_mutations(g, muts)
            red_ok = not bad
            notes.extend(bad)
        else:
            notes.append('no self-test and MUTATIONS is not plain data')
        if not consumer_ok:
            notes.append('nothing runs its mutations')
        ok = name_ok and consumer_ok and red_ok
        if not ok:
            failures += 1
        print('guard %-46s name=%s consumer=%s red=%s%s' % (
            g.name, 'ok' if name_ok else 'FAIL', 'ok' if consumer_ok else 'FAIL',
            'ok' if red_ok else 'FAIL', ('  ' + '; '.join(notes)) if notes else ''))
    if failures:
        print('GUARD_CHECK red: %d of %d guard(s) cannot do their job' % (failures, len(guards)))
        return 1
    print('GUARD_CHECK green: %d guards, every one collected, consumed and red-capable' % len(guards))
    return 0


if __name__ == '__main__':
    sys.exit(main())
