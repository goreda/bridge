#!/usr/bin/env python3
"""One field, one comparison rule: every place a tool compares a field must compare it the same way.

Why (main, 2026-12-26, after four rounds of the same mistake): counting the FILES that read a field is not enough. The
same tool can compare the same field twice, in two branches, under two rules - and that is what happened: one branch
compared a clearance ref exactly and another compared it by prefix, an hour after the desk had said every path was
exact. A list of readers was the wrong unit; the unit is a comparison.

So this reads the comparisons, not the mentions: for a field name, every line that compares it is found, and a prefix
comparison is refused unless the line says why it must be one. A mention that compares nothing is counted separately,
because a field named in prose is not a reader.

Usage: tools/check-field-comparisons.py --field cleared_ref [--path tools/...]...
Exit: 0 = every comparison of the field uses equality, 1 = one uses a prefix, 2 = the file list is empty.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PREFIX = re.compile(r'startswith\s*\(')
EQUALITY = re.compile(r'(?<![=!<>])(==|!=)(?!=)')
ALLOW = re.compile(r'#\s*prefix-ok:\s*\S+')


def main(argv):
    field = argv[argv.index('--field') + 1] if '--field' in argv else 'cleared_ref'
    paths = [argv[i + 1] for i, a in enumerate(argv) if a == '--path']
    if not paths:
        found = sorted(str(p.relative_to(ROOT)) for p in (ROOT / 'tools').glob('*.py')
                       if field in p.read_text(encoding='utf-8', errors='replace'))
        paths = found
    if not paths:
        print('FIELD_COMPARISONS_NO_FILES the field %r is compared nowhere in tools/' % field)
        return 2
    comparisons = mentions = bad = annotated = 0
    refvars = re.compile(r'\b(pin|cref|cleared_ref|ref)\b')
    for rel in paths:
        p = pathlib.Path(rel)
        if not p.is_absolute():
            p = ROOT / rel
        for n, line in enumerate(p.read_text(encoding='utf-8', errors='replace').split('\n'), 1):
            if field not in line:
                continue
            has_prefix = bool(PREFIX.search(line))
            has_equality = bool(EQUALITY.search(line))
            if not (has_prefix or has_equality):
                mentions += 1
                continue
            comparisons += 1
            if has_prefix and ALLOW.search(line):
                annotated += 1
                comparisons += 1
                continue
            if has_prefix and not ALLOW.search(line):
                print('FIELD_PREFIX_COMPARISON %s:%d compares %s by prefix: %s'
                      % (rel, n, field, line.strip()[:90]))
                bad += 1
    # The second pass: a comparison of the field is not always on a line that names it. A loop over rows that reads
    # `ref` and compares it by prefix compares the field; the first version of this tool missed exactly that and
    # reported one comparison where there were two.
    for rel in paths:
        p = pathlib.Path(rel)
        if not p.is_absolute():
            p = ROOT / rel
        for n, line in enumerate(p.read_text(encoding='utf-8', errors='replace').split('\n'), 1):
            if field in line or not PREFIX.search(line):
                continue
            if not refvars.search(line):
                continue
            if ALLOW.search(line):
                annotated += 1
                comparisons += 1
                continue
            print('FIELD_PREFIX_COMPARISON %s:%d compares a ref by prefix in a file that reads %s: %s'
                  % (rel, n, field, line.strip()[:90]))
            bad += 1
            comparisons += 1
    print('FIELD_COMPARISONS field=%s files=%d comparisons=%d of_which_annotated=%d mentions_only=%d prefix=%d'
          % (field, len(paths), comparisons, annotated, mentions, bad))
    if bad:
        print('FIELD_COMPARISONS_RED prefix=%d' % bad)
        return 1
    print('FIELD_COMPARISONS_OK prefix=0')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
