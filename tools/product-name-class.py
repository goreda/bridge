#!/usr/bin/env python3
"""The product-file-name class, computed from the tree rather than stated.

Main, 2026-12-28 12:13: the pass certified `.swift` and the document said "carries no product file name", and the
gate passed the sentence because the gate used the same `.swift` definition. A gate that shares a definition with
the thing it checks cannot find the error in that definition.

So the class is: a name in the document that RESOLVES TO A PATH IN THE PRODUCT TREE. Not a suffix list, not an
extension. The measurement cannot inherit the document's mistake because it does not read the document's definition.

Usage: product-name-class.py [FILE...] [--repo DIR] [--by-ext]
"""
import argparse, os, re, subprocess, sys
from collections import Counter

CANDIDATE = re.compile(r'(?<![\w./-])([A-Za-z0-9_][A-Za-z0-9_.+-]*\.[A-Za-z0-9]{1,6})(?![\w-])')


def tree_index(repo):
    out = subprocess.run(['git', '-C', repo, 'ls-files'], capture_output=True, text=True).stdout
    base = {}
    for p in out.splitlines():
        base.setdefault(os.path.basename(p), []).append(p)
    return base


def scan(path, index):
    text = open(path, encoding='utf-8', errors='replace').read()
    hits = []
    for m in CANDIDATE.finditer(text):
        tok = m.group(1)
        if tok in index:
            hits.append((tok, index[tok][0]))
    return hits


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('files', nargs='*')
    ap.add_argument('--repo', default='/home/sandbox/work/gorav')
    ap.add_argument('--by-ext', action='store_true')
    a = ap.parse_args(argv[1:])
    index = tree_index(a.repo)
    print(f"PRODUCT_NAME_CLASS repo={a.repo} basenames_in_tree={len(index)}")
    for path in a.files:
        hits = scan(path, index)
        distinct = {t for t, _ in hits}
        ext = Counter(t.rsplit('.', 1)[-1].lower() for t in distinct)
        print(f"PRODUCT_NAME_CLASS_FILE {os.path.basename(path)} occurrences={len(hits)} distinct={len(distinct)} "
              f"by_extension=" + " ".join(f"{e}={n}" for e, n in ext.most_common()))
        if a.by_ext:
            for t, p in sorted({t: p for t, p in hits}.items()):
                print(f"  {t}\t{p}")


if __name__ == '__main__':
    main(sys.argv)
