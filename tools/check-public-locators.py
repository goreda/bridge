#!/usr/bin/env python3
"""Public text does not point at a place the reader cannot reach.

2026-12-26 (main): a ten-character product commit id sat in two public fields - a CLEARANCE row's cleared_ref and the
third field of the landed-no-landing-ref debt list - and both were found by 1ns reading the public copy. The class is
an off-repo landing reference: a commit id in the product repository, not a content digest and not a locator for a
payload inside the bridge.

This is not "no hex anywhere". Two things are exempt and named here so the next pass does not delete useful digests:
  1. 64-hex tokens - sha256 content digests, which are meant to be published (card digests, manifest digests). A digest
     identifies content; it does not resolve to a payload without the corpus.
  2. the two pin columns of docs/DISPATCH.tsv - packet_commit and superseded_packet_commit - which are bridge commit ids
     by design and resolve on this tree.
Everything else: a 7-40 hex token in a public text field is a locator for something the reader cannot open, and it is a
finding.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
# a token must carry at least one a-f letter: eight digits are a date (20261225), not a commit id
HEX7_40 = re.compile(r'(?<![0-9a-zA-Z])(?=[0-9a-f]*[a-f])[0-9a-f]{7,40}(?![0-9a-zA-Z])')
HEX64 = re.compile(r'(?<![0-9a-zA-Z])[0-9a-f]{64}(?![0-9a-zA-Z])')
PIN_COLUMNS = {'packet_commit', 'superseded_packet_commit'}


def cells_of(path):
    """(line number, column name, cell) for every cell of a tsv, header read by name."""
    text = path.read_text(encoding='utf-8', errors='replace').split('\n')
    if not text:
        return
    hdr = text[0].split('\t')
    for n, line in enumerate(text[1:], start=2):
        if not line.strip() or line.startswith('#'):
            continue
        for j, cell in enumerate(line.split('\t')):
            yield n, (hdr[j] if j < len(hdr) else 'col%d' % j), cell


def resolvable(tokens):
    """Which of these tokens this repository can open. A token that resolves here is a place the reader CAN reach."""
    import subprocess
    if not tokens:
        return set()
    inp = "\n".join(sorted(tokens)) + "\n"
    r = subprocess.run(['git', 'cat-file', '--batch-check=%(objectname)'], input=inp, capture_output=True, text=True,
                       cwd=str(ROOT))
    ok = set()
    for tok, line in zip(sorted(tokens), r.stdout.split('\n')):
        if line.strip() and 'missing' not in line and 'ambiguous' not in line:
            ok.add(tok)
    return ok


def main():
    surfaces = [ROOT / 'docs/DISPATCH.tsv', ROOT / 'docs/DISPATCH-NOTES.tsv', ROOT / 'docs/bridge/CLEARANCE.tsv']
    surfaces += sorted((ROOT / 'tools').glob('*debt*.txt'))
    seen = []
    tokens = set()
    for path in surfaces:
        if not path.exists():
            continue
        for n, col, cell in cells_of(path):
            if col in PIN_COLUMNS:
                continue
            found = HEX7_40.findall(HEX64.sub('', cell))
            if found:
                seen.append((path.relative_to(ROOT), n, col, found))
                tokens |= set(found)
    reachable = resolvable(tokens)
    findings = []
    for path, n, col, found in seen:
        for tok in found:
            if tok in reachable:
                continue
            findings.append('%s:%d LOCATOR %s carries %r - a 7-40 hex token that does not resolve in this repository, '
                            'so it points at a place the reader cannot open' % (path, n, col, tok))
    for f in findings:
        print(f)
    cells = sum(1 for p in surfaces if p.exists() for _ in cells_of(p))
    print('PUBLIC_LOCATORS surfaces=%d cells=%d tokens=%d reachable=%d findings=%d'
          % (len([p for p in surfaces if p.exists()]), cells, len(tokens), len(reachable), len(findings)))
    print('PUBLIC_LOCATORS_%s' % ('OK' if not findings else 'RED'))
    return 0 if not findings else 1


if __name__ == '__main__':
    sys.exit(main())
