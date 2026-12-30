#!/usr/bin/env python3
"""The three clauses that make the privacy certificate real, each named and each with its own line.

red-first               With no certificate for a payload's manifest the gate refuses and says the certificate is
                        missing; with the certificate present and matching, the same payload passes; one byte
                        changed and it refuses with the hash-mismatch line, not the missing line.
mutant                  The hash comparison removed from the gate: the gate accepts the changed payload. The clause
                        passes only when the real gate refuses and the mutant accepts, which is what proves the
                        comparison is the thing doing the refusing.
intake-actually-asks    A return carrying one of the private list's values, in a copy that never prints it, is
                        refused by tools/mirror-return.sh itself. If it passes, intake is still silent and the
                        certificate is a document about a check that does not run.

Run: python3 tools/test-check-bridge-privacy-certificate.py

It prints one line per clause with its own counts, then SELFTEST_OK clauses=4 pass=4. A clause that could not
measure prints NOT_RUN and the run is not green: a clause that measured nothing has not passed.
"""
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CHECKER = os.path.join(HERE, 'check-bridge-privacy.py')
MIRROR = os.path.join(HERE, 'mirror-return.sh')

# A made-up value for the fixture list. It is not one of the twelve, and it never leaves this file's temp tree.
SYNTHETIC = 'SYNTHETIC-VALUE-4F1C9E'

MUTANT_FROM = "same = [r for r in rows if r.get('manifest_sha256') == manifest_sha]"
MUTANT_TO = "same = list(rows)  # MUTANT: the hash comparison is removed, so any certificate satisfies any payload"


def run(args, cwd, env=None):
    e = dict(os.environ)
    if env:
        e.update(env)
    p = subprocess.run(args, cwd=cwd, capture_output=True, text=True, env=e)
    return p.returncode, (p.stdout or '') + (p.stderr or '')


def write(path, text):
    parent = os.path.dirname(path)
    if parent:
        os.makedirs(parent, exist_ok=True)
    with open(path, 'w', encoding='utf-8') as f:
        f.write(text)


def make_payload(base, files):
    for rel, text in files.items():
        write(os.path.join(base, rel), text)
    return base


def block_sha(path):
    with open(path, encoding='utf-8') as f:
        lines = [ln.rstrip('\n') for ln in f if ln.strip() and not ln.lstrip().startswith('#')]
    return hashlib.sha256(''.join(ln + '\n' for ln in lines).encode('utf-8')).hexdigest()


def fixture_list(base, version=7, value=SYNTHETIC):
    """A list and the identity record that sits beside it: the version, the value count, and the block hash."""
    path = os.path.join(base, 'private-values.tsv')
    write(path, '# version: %d\n%s\tfixture card\tfixture class\n' % (version, value))
    record = os.path.join(base, 'RESTRICTED-VALUES.version.tsv')
    write(record, '# version\tvalues_sha256\tvalues_checked\n%d\t%s\t1\n' % (version, block_sha(path)))
    return path


def first_private_value():
    """One value from the private list, for the intake fixture. It is never printed."""
    path = os.environ.get('BRIDGE_PRIVACY_VALUES', '')
    if not path:
        return None
    try:
        with open(path, encoding='utf-8') as f:
            for line in f:
                if not line.strip() or line.lstrip().startswith('#'):
                    continue
                value = line.split('\t')[0].strip()
                if value:
                    return value
    except OSError:
        return None
    return None


def clause_red_first(base):
    checks, passed, notes = 0, 0, []
    lst = fixture_list(base)
    payload = make_payload(os.path.join(base, 'payload'), {'a.txt': 'clean line\n', 'b.txt': 'another clean line\n'})
    root = os.path.join(base, 'tree')

    rc, out = run([sys.executable, CHECKER, '--certificate', payload, '--as', 'docs', '--root', root,
                   '--values', lst], cwd=base)
    checks += 1
    if rc == 0 and 'CERTIFICATE_ISSUED' in out and 'result=clean' in out:
        passed += 1
    else:
        notes.append('issuing a certificate for a clean payload did not succeed rc=%d' % rc)

    # A tree that has never issued a certificate: this is the "no certificate" case, and it is measured apart
    # from the changed-bytes case below, because the two refusals have to be different lines.
    other = make_payload(os.path.join(base, 'payload-other'), {'a.txt': 'other bytes entirely\n'})
    empty_root = os.path.join(base, 'tree-empty')
    rc, out = run([sys.executable, CHECKER, '--expect-certificate', other, '--root', empty_root], cwd=base)
    checks += 1
    if rc == 1 and 'CERTIFICATE_MISSING' in out:
        passed += 1
    else:
        notes.append('a payload in a tree with no certificate at all was not refused as MISSING rc=%d' % rc)

    rc, out = run([sys.executable, CHECKER, '--expect-certificate', payload, '--root', root], cwd=base)
    checks += 1
    if rc == 0 and 'CERTIFICATE_OK' in out:
        passed += 1
    else:
        notes.append('the certified payload was not accepted rc=%d' % rc)

    with open(os.path.join(payload, 'b.txt'), 'a', encoding='utf-8') as f:
        f.write('x')
    rc, out = run([sys.executable, CHECKER, '--expect-certificate', payload, '--root', root], cwd=base)
    checks += 1
    if rc == 1 and 'CERTIFICATE_MISMATCH' in out and 'CERTIFICATE_MISSING' not in out:
        passed += 1
    else:
        notes.append('one changed byte was not refused as MISMATCH rc=%d' % rc)
    return checks, passed, notes, {'payload': payload, 'root': root}


def clause_mutant(base, ctx):
    checks, passed, notes = 0, 0, []
    mutant = os.path.join(base, 'mutant-check-bridge-privacy.py')
    text = open(CHECKER, encoding='utf-8').read()
    if MUTANT_FROM not in text:
        return 1, 0, ['the line the mutation removes is not in the gate: %r' % MUTANT_FROM]
    write(mutant, text.replace(MUTANT_FROM, MUTANT_TO, 1))
    payload, root = ctx['payload'], ctx['root']

    rc, out = run([sys.executable, CHECKER, '--expect-certificate', payload, '--root', root], cwd=base)
    checks += 1
    if rc == 1 and 'CERTIFICATE_MISMATCH' in out:
        passed += 1
    else:
        notes.append('the real gate did not refuse the changed payload rc=%d' % rc)

    rc, out = run([sys.executable, mutant, '--expect-certificate', payload, '--root', root], cwd=base)
    checks += 1
    if rc == 0 and 'CERTIFICATE_OK' in out:
        passed += 1
    else:
        notes.append('the mutant did not accept the changed payload, so the comparison was not what refused it rc=%d'
                     % rc)
    return checks, passed, notes


def clause_intake_actually_asks(base):
    checks, passed, notes = 0, 0, []
    value = first_private_value()
    if not value:
        return 0, 0, ['BRIDGE_PRIVACY_VALUES is unset or unreadable, so no fixture can carry one of the twelve']
    tree = os.path.join(base, 'intake-tree')
    os.makedirs(os.path.join(tree, 'docs', 'bridge'), exist_ok=True)
    os.makedirs(os.path.join(tree, 'returns'), exist_ok=True)
    link = os.path.join(tree, 'tools')
    if not os.path.exists(link):
        os.symlink(HERE, link)
    payload = os.path.join(tree, 'returns', 'fixture-return')
    write(os.path.join(payload, 'notes.md'), 'a returned note\n%s\nand a line after it\n' % value)

    rc, out = run(['sh', 'tools/mirror-return.sh', 'returns/fixture-return', 'fixture mirror'],
                  cwd=tree, env={'BRIDGE_PRIVACY_VALUES': os.environ.get('BRIDGE_PRIVACY_VALUES', ''),
                                 'BRIDGE_PRIVACY_LIST_VERSION': os.environ.get('BRIDGE_PRIVACY_LIST_VERSION', '1')})
    checks += 1
    if rc != 0:
        passed += 1
    else:
        notes.append('intake accepted a return carrying one of the twelve values rc=%d' % rc)
    checks += 1
    if 'RETURN_MIRROR_RED' in out:
        passed += 1
    else:
        notes.append('intake did not print its refusal line')
    checks += 1
    if value not in out:
        passed += 1
    else:
        notes.append('the refusal printed the value itself')
    checks += 1
    if 'RESTRICTED_VALUE' in out:
        passed += 1
    else:
        notes.append('the refusal did not name the value class')
    return checks, passed, notes


def clause_version_guard(base):
    """The version is a claim, so it is checked: a value that moves without the version moving is red, and the same
    value with the version raised passes. Without this arm the version line is decoration."""
    checks, passed, notes = 0, 0, []
    lst = fixture_list(base, version=1)
    record = os.path.join(base, 'RESTRICTED-VALUES.version.tsv')
    payload = make_payload(os.path.join(base, 'guard-payload'), {'a.txt': 'clean line\n'})
    root = os.path.join(base, 'guard-tree')

    rc, out = run([sys.executable, CHECKER, '--certificate', payload, '--root', root, '--values', lst], cwd=base)
    checks += 1
    if rc == 0 and 'CERTIFICATE_ISSUED' in out:
        passed += 1
    else:
        notes.append('a list whose block matches its record did not certify rc=%d' % rc)

    # The value moves, the version does not: this is the red the version exists for.
    write(lst, '# version: 1\nSYNTHETIC-VALUE-MOVED-9A2B\tfixture card\tfixture class\n')
    rc, out = run([sys.executable, CHECKER, '--certificate', payload, '--root', root, '--values', lst], cwd=base)
    checks += 1
    if rc == 1 and 'CERTIFICATE_LIST_CHANGED_WITHOUT_VERSION' in out:
        passed += 1
    else:
        notes.append('a value that moved without the version moving was not refused rc=%d' % rc)

    # The same change with the version raised in both places: green again.
    write(lst, '# version: 2\nSYNTHETIC-VALUE-MOVED-9A2B\tfixture card\tfixture class\n')
    write(record, '# version\tvalues_sha256\tvalues_checked\n2\t%s\t1\n' % block_sha(lst))
    rc, out = run([sys.executable, CHECKER, '--certificate', payload, '--root', root, '--values', lst], cwd=base)
    checks += 1
    if rc == 0 and 'CERTIFICATE_ISSUED' in out:
        passed += 1
    else:
        notes.append('a raised version with a matching record did not certify rc=%d' % rc)
    return checks, passed, notes


def main():
    base = tempfile.mkdtemp(prefix='certificate-selftest-')
    total_checks = 0
    clauses = 0
    ok_clauses = 0
    try:
        checks, passed, notes, ctx = clause_red_first(base)
        total_checks += checks
        clauses += 1
        ok_clauses += 1 if checks and passed == checks else 0
        print('CLAUSE red-first checks=%d pass=%d verdict=%s%s'
              % (checks, passed, 'PASS' if checks and passed == checks else 'FAIL',
                 '' if passed == checks else ' - ' + '; '.join(notes)))

        checks, passed, notes = clause_mutant(base, ctx)
        total_checks += checks
        clauses += 1
        ok_clauses += 1 if checks and passed == checks else 0
        print('CLAUSE mutant checks=%d pass=%d verdict=%s%s'
              % (checks, passed, 'PASS' if checks and passed == checks else 'FAIL',
                 '' if passed == checks else ' - ' + '; '.join(notes)))

        checks, passed, notes = clause_version_guard(base)
        total_checks += checks
        clauses += 1
        ok_clauses += 1 if checks and passed == checks else 0
        print('CLAUSE version-guard checks=%d pass=%d verdict=%s%s'
              % (checks, passed, 'PASS' if checks and passed == checks else 'FAIL',
                 '' if passed == checks else ' - ' + '; '.join(notes)))

        checks, passed, notes = clause_intake_actually_asks(base)
        total_checks += checks
        clauses += 1
        if checks == 0:
            print('CLAUSE intake-actually-asks checks=0 pass=0 verdict=NOT_RUN - %s' % '; '.join(notes))
        else:
            ok_clauses += 1 if passed == checks else 0
            print('CLAUSE intake-actually-asks checks=%d pass=%d verdict=%s%s'
                  % (checks, passed, 'PASS' if passed == checks else 'FAIL',
                     '' if passed == checks else ' - ' + '; '.join(notes)))
    finally:
        shutil.rmtree(base, ignore_errors=True)

    if ok_clauses == clauses:
        print('SELFTEST_OK clauses=%d pass=%d checks=%d' % (clauses, ok_clauses, total_checks))
        return 0
    print('SELFTEST_FAIL clauses=%d pass=%d checks=%d - a clause that did not pass is not a clause that passed'
          % (clauses, ok_clauses, total_checks))
    return 1


if __name__ == '__main__':
    sys.exit(main())
