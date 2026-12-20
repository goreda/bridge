#!/usr/bin/env python3
"""A symbol's home is generated, never hand-written.

Why this exists: every harness that compiles a slice used to carry its own list
of symbols, and every one of those lists went stale the same way - a symbol
moved, or a sliced declaration started reaching a second type, and the harness
died on "cannot find X in scope" in a receipt nobody could read. The list was a
second copy of a fact the tree already holds.

This module derives the fact from the tree: every top-level type declaration in
Sources/gor, its file and its line, and the transitive closure of the symbols a
slice reaches. A harness asks for its roots and gets the full list.

  python3 Tests/Structure/slice_manifest.py --write architecture/slice-manifest.tsv
  python3 Tests/Structure/slice_manifest.py --closure SourceFormat,VDAStreamRunner
"""
import importlib.util
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
DECL = re.compile(r'^(?:@\w+\s+)*(?:public |internal |private |fileprivate |final |open )*'
                  r'(struct|enum|class|protocol|actor|typealias)\s+([A-Za-z_][A-Za-z0-9_]*)', re.M)
IDENT = re.compile(r'\b([A-Z][A-Za-z0-9_]{2,})\b')


def _pp(root):
    spec = importlib.util.spec_from_file_location('pp_split', HERE / 'pp_split.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def declarations(root):
    """{symbol: (path relative to root, line)} for every top-level declaration under Sources/gor."""
    root = pathlib.Path(root)
    src = root / 'Sources' / 'gor'
    out = {}
    for path in sorted(src.rglob('*.swift')):
        text = path.read_text(errors='replace')
        for m in DECL.finditer(text):
            name = m.group(2)
            line = text[:m.start()].count('\n') + 1
            out.setdefault(name, (str(path.relative_to(root)), line))
    return out


def closure(root, roots):
    """The slice list for a set of root symbols: each root and every declared symbol its body reaches."""
    root = pathlib.Path(root)
    decls = declarations(root)
    pp = _pp(root)
    seen = []
    queue = list(roots)
    missing = []
    while queue:
        sym = queue.pop(0)
        if sym in seen:
            continue
        if sym not in decls:
            missing.append(sym)
            continue
        seen.append(sym)
        try:
            body = pp.symbol_text(root, sym)
        except Exception:
            body = ''
        for ident in set(IDENT.findall(body)):
            if ident in decls and ident not in seen:
                queue.append(ident)
    return seen, missing, decls


def main(argv):
    root = pathlib.Path(argv[1]) if len(argv) > 1 and not argv[1].startswith('--') else pathlib.Path('.').resolve()
    args = [a for a in argv[1:] if a.startswith('--') or '=' in a or not a.startswith('-')]
    if '--write' in argv:
        out = pathlib.Path(argv[argv.index('--write') + 1])
        decls = declarations(root)
        rows = ['symbol\tfile\tline']
        for name, (path, line) in sorted(decls.items()):
            rows.append('%s\t%s\t%d' % (name, path, line))
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text('\n'.join(rows) + '\n')
        print('slice manifest written: %s (%d symbols)' % (out, len(decls)))
        return 0
    if '--closure' in argv:
        roots = argv[argv.index('--closure') + 1].split(',')
        seen, missing, decls = closure(root, roots)
        for sym in seen:
            print('%s\t%s\t%d' % (sym, decls[sym][0], decls[sym][1]))
        if missing:
            print('MISSING %s' % ','.join(missing), file=sys.stderr)
            return 2
        return 0
    print(__doc__)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
