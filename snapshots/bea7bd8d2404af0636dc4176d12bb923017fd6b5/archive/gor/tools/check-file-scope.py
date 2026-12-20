#!/usr/bin/env python3
"""check-file-scope.py - a brace inside a string or a comment is not a scope brace.

Block 2487 (BB2a, R4): a harness that copies product code and compiles it at file scope, and a
scanner that reads a file's structure by counting every brace it can see, fail the same way - both
judge a program by text the compiler does not read that way. Torrent.swift carries regex literals
such as #"^[a-fA-F0-9]{24}$"# and IPC payloads such as #"{"command":["set","cache","yes"]}"#. A
counter that adds those up reports a defect the compiler does not have, and a fix aimed at that
count edits a file that was never broken.

The scan strips line comments, block comments (nested, as Swift allows) and string literals
(including raw #"..."# strings and multi-line \"\"\"...\"\"\"), then walks the code that is left and
tracks brace depth.

  code-only (default)  depth from code alone. A file that ends at depth 0 and never steps negative
                       is CLEAN. A negative step is `stray-closer`; a non-zero end is `unclosed`.
  --naive              count every brace, literals included, the way the broken harnesses did.
                       `brace-in-literal` names the first brace the code-only scan would not have
                       counted, so the difference between the two readings is a number and not an
                       opinion.

Usage:
  python3 tools/check-file-scope.py archive/gor/Sources/gor            # scan a tree
  python3 tools/check-file-scope.py archive/gor/Sources/gor --warn     # report, always exit 0
  python3 tools/check-file-scope.py path/to/File.swift --naive         # the broken reading, for tests

Exit: 0 clean, 1 findings, 3 nothing to scan.
"""
import argparse
import os
import re
import sys

RAW_START = re.compile(r'(#*)("""|")')


def scan(text):
    """(code_braces, literal_braces, last_line).

    code_braces and literal_braces are [(line, brace)] in file order; a brace inside a comment or a
    string literal goes to literal_braces, every other one to code_braces.
    """
    code, literal = [], []
    i, n, line = 0, len(text), 1
    while i < n:
        c = text[i]
        if c == '\n':
            line += 1
            i += 1
            continue
        if text.startswith('//', i):
            j = text.find('\n', i)
            j = n if j < 0 else j
            for k in range(i, j):
                if text[k] in '{}':
                    literal.append((line, text[k]))
            i = j
            continue
        if text.startswith('/*', i):
            depth, j = 1, i + 2
            while j < n and depth:
                if text.startswith('/*', j):
                    depth, j = depth + 1, j + 2
                elif text.startswith('*/', j):
                    depth, j = depth - 1, j + 2
                else:
                    if text[j] == '\n':
                        line += 1
                    elif text[j] in '{}':
                        literal.append((line, text[j]))
                    j += 1
            i = j
            continue
        m = RAW_START.match(text, i)
        if m and (m.group(1) or m.group(2) == '"'):
            hashes, quote = len(m.group(1)), m.group(2)
            close = quote + '#' * hashes
            j = m.end()
            while j < n:
                if quote == '"' and text[j] == '\\' and not hashes:
                    j += 2
                    continue
                if text.startswith(close, j):
                    j += len(close)
                    break
                if text[j] == '\n':
                    line += 1
                elif text[j] in '{}':
                    literal.append((line, text[j]))
                j += 1
            i = j
            continue
        if c in '{}':
            code.append((line, c))
        i += 1
    return code, literal, line


def findings(text, naive=False):
    code, literal, last = scan(text)
    events = sorted(code + literal, key=lambda e: e[0]) if naive else code
    out, depth = [], 0
    for ln, brace in events:
        depth += 1 if brace == '{' else -1
        if depth < 0:
            out.append((ln, 'stray-closer', 'a closing brace with nothing open at file scope'))
            depth = 0
    if depth:
        out.append((last, 'unclosed', 'the file ends at depth %d' % depth))
    if naive and literal:
        ln, brace = literal[0]
        out.insert(0, (ln, 'brace-in-literal',
                       "the first '%s' the code-only scan does not count is inside a string or a comment" % brace))
    return out, len(code), len(literal), last


def files_under(path):
    if os.path.isfile(path):
        return [path]
    out = []
    for dirpath, dirnames, filenames in os.walk(path):
        dirnames[:] = sorted(d for d in dirnames if d not in ('.build', '__pycache__'))
        for name in sorted(filenames):
            if name.endswith('.swift'):
                out.append(os.path.join(dirpath, name))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('path', help='a .swift file or a directory to walk')
    ap.add_argument('--naive', action='store_true',
                    help='count braces inside strings and comments too (the reading this tool exists to replace)')
    ap.add_argument('--warn', action='store_true', help='report and always exit 0')
    a = ap.parse_args(argv)
    targets = files_under(a.path)
    if not targets:
        print('FILE_SCOPE NOT_RUN no .swift file under %s' % a.path)
        return 0 if a.warn else 3
    bad = 0
    for path in targets:
        with open(path, encoding='utf-8', errors='replace') as f:
            text = f.read()
        found, ncode, nlit, last = findings(text, a.naive)
        if found:
            bad += 1
            for ln, kind, detail in found:
                print('FILE_SCOPE %s:%d %s - %s' % (path, ln, kind, detail))
        else:
            print('FILE_SCOPE %s:%d clean depth=0 code_braces=%d ignored_in_literals=%d'
                  % (path, last, ncode, nlit))
    print('FILE_SCOPE files=%d flagged=%d mode=%s' % (len(targets), bad, 'naive' if a.naive else 'code-only'))
    if a.warn:
        return 0
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
