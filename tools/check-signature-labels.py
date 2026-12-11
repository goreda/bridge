#!/usr/bin/env python3
"""Rule 46: compare a declaration's parameter labels against every call site mechanically.

Reading the two files is not the check. The check prints the declaration and each call
site side by side with the labels compared position by position, so a mismatch is a
visible line, not something a reader has to notice.

Usage: tools/check-signature-labels.py IMPL[,IMPL2,...] TEST.swift FUNC [FUNC ...]
Exit 0 when every call site matches, 1 otherwise.
"""
import re
import sys


def strip_noise(src):
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith('//', i):
            while i < n and src[i] != '\n':
                i += 1
        elif src.startswith('/*', i):
            i = src.find('*/', i)
            i = n if i < 0 else i + 2
        elif c == '"':
            i += 1
            while i < n and src[i] != '"':
                i += 2 if src[i] == '\\' else 1
            i += 1
            out.append('""')
        else:
            out.append(c)
            i += 1
    return ''.join(out)


def paren_args(src, start):
    """Return the text inside the paren that opens at or after `start`."""
    i = src.index('(', start)
    depth, j = 0, i
    while j < len(src):
        if src[j] == '(':
            depth += 1
        elif src[j] == ')':
            depth -= 1
            if depth == 0:
                return src[i + 1:j], i
        j += 1
    raise ValueError('unbalanced parens')


def split_top(text):
    parts, depth, cur = [], 0, ''
    for ch in text:
        if ch in '([<':
            depth += 1
        elif ch in ')]>':
            depth -= 1
        if ch == ',' and depth == 0:
            parts.append(cur)
            cur = ''
        else:
            cur += ch
    if cur.strip():
        parts.append(cur)
    return [p.strip() for p in parts]


def label_of(arg):
    m = re.match(r'([A-Za-z_][A-Za-z0-9_]*)\s*:(?!:)', arg)
    return m.group(1) + ':' if m else '(unlabelled)'


def declaration(src, func):
    m = re.search(r'\bfunc\s+' + re.escape(func) + r'\s*(?:<[^>]*>)?\s*\(', src)
    if not m:
        return None
    args, _ = paren_args(src, m.start())
    labels = []
    for a in split_top(args):
        labels.append(label_of(a))
    return labels


def call_sites(src, func):
    sites = []
    for m in re.finditer(r'(?<![A-Za-z0-9_.])' + re.escape(func) + r'\s*\(', src):
        line = src.count('\n', 0, m.start()) + 1
        args, _ = paren_args(src, m.start())
        sites.append((line, [label_of(a) for a in split_top(args)]))
    return sites


def main():
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    impl_paths = sys.argv[1].split(',')
    test_path, funcs = sys.argv[2], sys.argv[3:]
    impls = [(p, strip_noise(open(p).read())) for p in impl_paths]
    test = strip_noise(open(test_path).read())
    ok_all = True
    for func in funcs:
        decl, impl_path = None, None
        for path, impl in impls:
            decl = declaration(impl, func)
            if decl is not None:
                impl_path = path
                break
        if decl is None:
            print('%s: DECLARATION NOT FOUND in %s -> cannot check, treated as a failure'
                  % (func, ', '.join(impl_paths)))
            ok_all = False
            continue
        print('%s declaration in %s:' % (func, impl_path))
        print('    %s' % ' | '.join(decl))
        sites = call_sites(test, func)
        print('%s call sites in %s: %d' % (func, test_path, len(sites)))
        for line, labels in sites:
            ok = labels == decl
            ok_all = ok_all and ok
            print('    line %-4d %s | %s' % (line, ' | '.join(labels), 'OK' if ok else 'MISMATCH'))
        print('')
    print('SIGNATURE_LABELS_%s' % ('MATCH' if ok_all else 'MISMATCH'))
    return 0 if ok_all else 1


if __name__ == '__main__':
    sys.exit(main())
