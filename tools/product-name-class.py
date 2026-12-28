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


# The product tree is the set of trees we ship. The gor application tree is vendored inside the private repo at
# archive/gor and is the fifth one; without it three plugin and config names resolve nowhere and a resolution count
# reads zero over real product names (2026-12-28: that is exactly what happened).
#
# THIS FILE NAMES NO REAL PRODUCT FILE, and the examples above are described rather than quoted. A tool that counts a
# class should not carry members of that class in its own documentation: the note's words were inside the file it
# measured, and a counter's words are inside the file it publishes. If you add an example here, make it synthetic.
DEFAULT_TREES = [
    ('gorav', '/home/sandbox/work/gorav', None),
    ('middots', '/home/sandbox/work/middots', None),
    ('middots-mailing', '/home/sandbox/work/middots-mailing', None),
    ('kni', '/home/sandbox/work/kni', None),
    ('gor-app', '/home/sandbox/work/instinct', 'archive/gor'),
]
# NO EXCLUSION ON SHAPE (main, 2026-12-28 12:20): if a name resolves to a path in a product tree, it counts. "Reads
# like a tool script" is a guess about a file's importance, and importance was never part of the class. A counter
# that drops a name for looking like a script has put a stated definition back in place of a computed one.


def tree_index(trees):
    base = {}
    for name, repo, sub in trees:
        cmd = ['git', '-C', repo, 'ls-files'] + ([sub] if sub else [])
        out = subprocess.run(cmd, capture_output=True, text=True).stdout
        for p in out.splitlines():
            base.setdefault(os.path.basename(p), []).append(p)
    return base


def scan(path, index):
    """The note's own words sit inside the file it measures: a counter that scans the whole document counts the
    record of the measurement as content, and the note then inflates the number it cites (main, 2026-12-28 12:18).
    The exclusion is structural - every blockquote line, wherever it sits - not a line range, because a range goes
    wrong the next time the note changes length, which is the same defect as a stated label range."""
    lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
    body = [(i + 1, l) for i, l in enumerate(lines) if not l.lstrip().startswith('>')]
    excluded = len(lines) - len(body)
    hits = []
    for _, l in body:
        for m in CANDIDATE.finditer(l):
            tok = m.group(1)
            if tok in index:
                hits.append((tok, index[tok][0]))
    return hits, excluded


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('files', nargs='*')
    ap.add_argument('--repo', default='')
    ap.add_argument('--by-ext', action='store_true')
    a = ap.parse_args(argv[1:])
    trees = DEFAULT_TREES if not a.repo else [('explicit', a.repo, None)]
    index = tree_index(trees)
    print("PRODUCT_NAME_CLASS trees=" + ",".join(n for n, _, _ in trees) + f" basenames={len(index)}")

    for path in a.files:
        hits, excluded = scan(path, index)
        distinct = {t for t, _ in hits}
        ext = Counter(t.rsplit('.', 1)[-1].lower() for t in distinct)
        print(f"PRODUCT_NAME_CLASS_FILE {os.path.basename(path)} note_lines_excluded={excluded} "
              f"occurrences={len(hits)} distinct={len(distinct)} "
              f"by_extension=" + " ".join(f"{e}={n}" for e, n in ext.most_common()))
        if a.by_ext:
            for t, p in sorted({t: p for t, p in hits}.items()):
                print(f"  {t}\t{p}")


if __name__ == '__main__':
    main(sys.argv)
