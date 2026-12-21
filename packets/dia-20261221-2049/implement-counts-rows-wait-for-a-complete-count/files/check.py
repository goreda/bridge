#!/usr/bin/env python3
"""counts rows wait for a complete count.

Two things are measured over the gate as it ships at 0c4100db1:

  * every owned violation family, rendered with its own placeholders, reaches a full (path, rule) key through
    rel_of and count_key - 29 of 29 - and three of those keys take their path from a fixed branch rather than
    from the message text;
  * the mode prints its rows before it decides the count is complete, so a tree with one unreadable Swift file
    prints the same rows as a complete tree, then COUNTS INCOMPLETE and exit 1. The rows cannot be read as the
    count table in that state.
"""
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

here = Path(__file__).resolve().parent
gate = here / 'gate.sh'
if not gate.is_file():
    print('REFUSED no gate at %s' % gate)
    print('CHECKS counts-rows checks=1 pass=0 fail=1')
    sys.exit(1)
src = gate.read_text(encoding='utf-8', errors='replace')
fails = checks = 0


def check(name, ok, detail=''):
    global fails, checks
    checks += 1
    if not ok:
        fails += 1
    print('CHECK %s %s%s' % (name, 'PASS' if ok else 'FAIL', (' ' + detail) if detail else ''))


def functions(text):
    """The gate's own rule_of and count_key, lifted out of the shell heredoc without its execution."""
    a = text.index('def rule_of(')
    b = text.index('if counts_mode:')
    ns = {'re': re, 'pathlib': __import__('pathlib'), 'os': __import__('os')}
    exec(text[a:b], ns)
    return ns


ROOT = '/tmp/counts-rows-fixture/root'
VALUES = {
    'f': ROOT + '/Sources/gor/Station/File.swift', 'rel': 'Sources/gor/Station/File.swift',
    'rel!r': "'Sources/gor/Station/File.swift'", 'root': ROOT, 'tdir': ROOT + '/Sources/gor/Station',
    'pm': ROOT + '/Package.swift', 'manifest': ROOT + '/Package.swift',
    'name': 'GorAVStation', 'name!r': "'GorAVStation'", 'kind': 'target', 'stem': 'File',
    'topic': 'Station', 'parts[1]': 'Station', 'parts[2]': 'Station', 'n': '4001',
    '_we': '[Errno 13] Permission denied', 'type(e).__name__': 'UnicodeDecodeError', 'e': 'x',
    'st': 'Station', 'bad': '1', 'miss': '2', 'len(actual)': '3', 'len(vsrc)': '4',
    'lock.get("revision","?")[:12]': 'abcdef123456', 'sorted(table)': '[A]', 'sorted(lists)': '[B]',
    'sorted(station_files)': '[C]', 'table[st]': '5', 'clist': '[d]', 'cn': '6', 'actual': '[e]',
    'hit.group(1)!r': "'Test'", 'nm': 'FileTest', 'raw.strip()[:60]': 'x', 'rs[:60]': 'y', 'base': 'File',
}


def render(family):
    return re.sub(r'\{([^}]+)\}', lambda m: VALUES.get(m.group(1), 'X'), family)


families = sorted(set(re.findall(r"viol\(f?'([^']*)'", src)))
owned = [f for f in families if not f.startswith(('unevaluated', 'gate12:'))]
check('the_gate_emits_forty_families_and_twenty_nine_are_owned',
      len(families) == 40 and len(owned) == 29, 'families=%d owned=%d' % (len(families), len(owned)))

ns = functions(src)
keyed = [(f, ns['count_key'](render(f), Path(ROOT))) for f in owned]
drops = [f for f, k in keyed if k is None]
check('each_owned_family_reaches_a_full_path_and_rule_key',
      not drops, 'keyed=%d of %d' % (len(owned) - len(drops), len(owned)))

from_message = [f for f, k in keyed if k is not None and ns['rel_of'](render(f), Path(ROOT)) is not None]
branch_paths = sorted(set(k for f, k in keyed if k is not None and ns['rel_of'](render(f), Path(ROOT)) is None))
check('seven_owned_keys_take_their_path_from_a_count_key_branch_rather_than_rel_of',
      len(owned) - len(from_message) == 7
      and branch_paths == [('.', 'NO-VALID-HEADERS'), ('Packages/gorav', 'VENDOR-DRIFT'),
                           ('Sources/gor/Station', 'MANIFEST'), ('docs/STATIONS.tsv', 'PLACEMENT')],
      'branch=%d of %d, from the message=%d, branch keys=%s'
      % (len(owned) - len(from_message), len(owned), len(from_message), branch_paths))


def fixture(base, unreadable):
    root = base / 'root'
    (root / 'Sources/gor/Station').mkdir(parents=True)
    (root / 'docs').mkdir(parents=True)
    (root / 'docs/STATIONS.tsv').write_text('station\nStation\n')
    (root / 'Sources/gor/Station/Good.swift').write_text(
        '// Station/Good.swift\n// good file\n// Uses: none\n// Engine: none\nstruct Good {}\n')
    (root / 'Sources/gor/Station/NoHeader.swift').write_text('// Station/NoHeader.swift\nstruct NoHeader {}\n')
    if unreadable:
        (root / 'Sources/gor/Station/Broken.swift').write_bytes(b'// Station/Broken.swift\n\xff\xfe bad bytes\n')
    return root


def run(root):
    p = subprocess.run(['sh', str(gate), '--counts', str(root)], capture_output=True, text=True)
    rows = [ln for ln in p.stdout.splitlines() if ln.count('\t') == 2 and not ln.startswith('check-structure:')]
    return p.returncode, rows, p.stdout


tmp = Path(tempfile.mkdtemp(prefix='counts-rows-'))
try:
    rc_a, rows_a, out_a = run(fixture(tmp / 'a', unreadable=False))
    rc_b, rows_b, out_b = run(fixture(tmp / 'b', unreadable=True))
finally:
    shutil.rmtree(tmp, ignore_errors=True)

check('a_complete_tree_prints_its_rows_and_exits_zero', rc_a == 0 and len(rows_a) == 3,
      'exit=%d rows=%d' % (rc_a, len(rows_a)))
check('an_unreadable_swift_file_still_prints_rows_before_the_refusal',
      rc_b == 1 and 'COUNTS INCOMPLETE' in out_b and len(rows_b) == 3,
      'exit=%d rows=%d incomplete_line=%s' % (rc_b, len(rows_b), 'yes' if 'COUNTS INCOMPLETE' in out_b else 'no'))
check('the_row_set_is_the_same_with_and_without_the_unreadable_file',
      rows_a == rows_b, 'rows=%s' % (' | '.join(rows_b)))

order_ok = src.index('for k in sorted(counts):') < src.index('if incomplete:')
check('the_rows_print_before_the_completeness_decision', order_ok,
      'row loop at %d, decision at %d' % (src.index('for k in sorted(counts):'), src.index('if incomplete:')))

moved = src.replace("""    for k in sorted(counts):
        print(f'{k[0]}\\t{k[1]}\\t{counts[k]}')
    if incomplete:
        for v in incomplete:
            print(f'check-structure: COUNTS INCOMPLETE: {v}')
        sys.exit(1)
""", """    if incomplete:
        for v in incomplete:
            print(f'check-structure: COUNTS INCOMPLETE: {v}')
        sys.exit(1)
    for k in sorted(counts):
        print(f'{k[0]}\\t{k[1]}\\t{counts[k]}')
""")
arm_ok = moved != src and moved.index('for k in sorted(counts):') > moved.index('if incomplete:')
check('arm_moving_the_row_loop_after_the_decision_flips_the_order_check', arm_ok,
      'mutated=%s' % ('yes' if moved != src else 'no'))

a0 = src.index('def rel_of(v, root):')
a1 = src.index('def count_key(', a0)
ns2 = functions(src[:a0] + 'def rel_of(v, root):\n    return None\n\n\n' + src[a1:])
dropped = [f for f in owned if ns2['count_key'](render(f), Path(ROOT)) is None]
check('arm_a_rel_of_without_path_extraction_drops_the_coverage_count', len(dropped) > 0,
      'families losing their key: %d of %d' % (len(dropped), len(owned)))

print('CHECKS counts-rows checks=%d pass=%d fail=%d' % (checks, checks - fails, fails))
sys.exit(0 if fails == 0 else 1)
