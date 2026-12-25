#!/usr/bin/env python3
"""Rule 46: compare a declaration's parameter labels against every call site mechanically.

Reading the two files is not the check. The check prints the declaration and each call
site side by side with the labels compared position by position, so a mismatch is a
visible line, not something a reader has to notice.

Usage: tools/check-signature-labels.py SRC[,SRC2,...] TEST.swift FUNC [FUNC ...]

SRC is a .swift file or a directory; a directory expands to every *.swift file in it,
sorted, so `files/` is enough for a packet that carries several implementation files.
Give every file a declaration may live in: a symbol whose declaration is not among the
files given fails the check and says which files it looked in, because "I did not pass
that file" and "that symbol does not exist" must not look the same.

Exit 0 when every call site matches, 1 otherwise.
"""
import os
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
    prev = ''
    for ch in text:
        if ch in '([<':
            depth += 1
        elif ch == '>' and prev == '-':
            pass                      # the arrow of a closure type is not a generic close
        elif ch in ')]>':
            depth -= 1
        if ch == ',' and depth == 0:
            parts.append(cur)
            cur = ''
        else:
            cur += ch
        prev = ch
    if cur.strip():
        parts.append(cur)
    return [p.strip() for p in parts]


def top_level_colon(text):
    depth = 0
    for i, ch in enumerate(text):
        if ch in '([<{':
            depth += 1
        elif ch in ')]>}':
            depth -= 1
        elif ch == ':' and depth == 0:
            return i
    return -1


def label_of(arg):
    """The external label of one parameter or one argument.

    Handles Swift's two-word form: `from store: ObservationStore` declares the label
    `from`, and a leading `_` is the unlabelled form (`_ t: HostTransform`).
    """
    idx = top_level_colon(arg)
    if idx < 0:
        return '(unlabelled)'
    words = arg[:idx].split()
    if not words or words[0] == '_':
        return '(unlabelled)'
    return words[0] + ':'


def declaration(src, func):
    m = re.search(r'\bfunc\s+' + re.escape(func) + r'\s*(?:<[^>]*>)?\s*\(', src)
    if not m:
        return None
    args, _ = paren_args(src, m.start())
    labels = []
    for a in split_top(args):
        lab = label_of(a)
        # a parameter with a default value may be omitted at the call site
        if '=' in a[top_level_colon(a) + 1:]:
            lab = lab + '?'
        labels.append(lab)
    return labels


def labels_match(decl, labels):
    """True when the call passes the declaration's labels, omitting only trailing defaults."""
    if len(labels) > len(decl):
        return False
    for want, got in zip(decl[:len(labels)], labels):
        if want.rstrip('?') != got:
            return False
    return all(d.endswith('?') for d in decl[len(labels):])


def call_sites(src, func):
    sites = []
    for m in re.finditer(r'(?<![A-Za-z0-9_])' + re.escape(func) + r'\s*\(', src):
        line = src.count('\n', 0, m.start()) + 1
        args, _ = paren_args(src, m.start())
        sites.append((line, [label_of(a) for a in split_top(args)]))
    return sites


def main():
    # An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09):
    # this gate has no flags, so a -- argument is a caller's mistake and reading it as a path either fails with
    # a confusing message or, worse, scans a directory that does not exist and reports clean.
    _bad = [a for a in sys.argv[1:] if a.startswith("--")]
    if _bad:
        print("BAD_ARG %s: this gate takes no flags and does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
        sys.exit(2)
    if len(sys.argv) < 4:
        # 2026-12-25 (main): the docstring printed and no verdict token did, so a run that could not start read as
        # documentation. The token names the missing input and the exit code is non-zero.
        missing = ' and '.join(m for m, have in (('<implementation files>', len(sys.argv) >= 2),
                                                ('<test file>', len(sys.argv) >= 3),
                                                ('<symbol>', len(sys.argv) >= 4)) if not have)
        print('SIGNATURE_LABELS_NOT_RUN missing %s, so this gate did not run' % missing)
        print(__doc__)
        return 2
    impl_paths = []
    for given in sys.argv[1].split(','):
        given = given.strip()
        if os.path.isdir(given):
            impl_paths.extend(sorted(os.path.join(given, f) for f in os.listdir(given) if f.endswith('.swift')))
        else:
            impl_paths.append(given)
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
            print('declaration not found in the files given: %s' % func)
            print('  files given: %s' % ', '.join(impl_paths))
            print('  a symbol whose declaration is not among the files given cannot be checked, so this is a failure.')
            print('  example: python3 tools/check-signature-labels.py packets/<block>/<card>/files %s readNumber' % test_path)
            ok_all = False
            continue
        print('%s declaration in %s:' % (func, impl_path))
        print('    %s' % ' | '.join(decl))
        sites = call_sites(test, func)
        print('%s call sites in %s: %d' % (func, test_path, len(sites)))
        for line, labels in sites:
            ok = labels_match(decl, labels)
            ok_all = ok_all and ok
            print('    line %-4d %s | %s' % (line, ' | '.join(labels), 'OK' if ok else 'MISMATCH'))
        print('')
    print('SIGNATURE_LABELS_%s' % ('MATCH' if ok_all else 'MISMATCH'))
    return 0 if ok_all else 1


if __name__ == '__main__':
    sys.exit(main())
