#!/usr/bin/env python3
"""Classify a check-structure.sh output by the rule vocabulary of the gate that produced it.

The classes are the gate's own: a line is put in a class only if the gate source that printed it knows that rule.
A line the classifier cannot map is counted as UNCLASSIFIED and stays in the total; nothing is dropped.
"""
import pathlib

PREFIX = 'check-structure: VIOLATION '
PLACEMENT = ('missing docs/STATIONS.tsv', 'missing STATIONS.tsv', 'unknown station',
             'root-level Swift must live', 'gor placement must be one level')
TOKENS = ('F1:', 'F2:', 'S2:', 'S4:', 'gate12:', 'vendor-drift:')


def classify_line(body):
    if body.startswith('header'):
        return 'header'
    for t in TOKENS:
        if body.startswith(t):
            return t.rstrip(':')
    if body.startswith('gorav'):
        return 'MANIFEST'
    for p in PLACEMENT:
        if body.startswith(p):
            return 'PLACEMENT'
    if body.startswith('nothing checked'):
        return 'NO-VALID-HEADERS'
    return 'UNCLASSIFIED'


def classify_text(text):
    counts, unclassified, total = {}, [], 0
    for line in text.splitlines():
        if not line.startswith(PREFIX):
            continue
        total += 1
        cls = classify_line(line[len(PREFIX):])
        if cls == 'UNCLASSIFIED':
            unclassified.append(line)
        counts[cls] = counts.get(cls, 0) + 1
    return total, counts, unclassified


def in_vocabulary(cls, gate_text):
    """True when the gate source itself knows this rule."""
    if cls == 'header':
        return 'header:' in gate_text
    if cls == 'PLACEMENT':
        return 'STATIONS.tsv' in gate_text and 'unknown station' in gate_text
    if cls == 'MANIFEST':
        return 'gorav' in gate_text
    if cls == 'NO-VALID-HEADERS':
        return 'nothing checked' in gate_text
    return (cls + ':') in gate_text


def report(name, path, gate):
    text = pathlib.Path(path).read_text(encoding='utf-8')
    gate_text = pathlib.Path(gate).read_text(encoding='utf-8')
    total, counts, unc = classify_text(text)
    print('CLASSIFY %s total=%d %s unclassified=%d' % (
        name, total, ' '.join('%s=%d' % (k, counts[k]) for k in sorted(counts)), len(unc)))
    for k in sorted(counts):
        if k == 'UNCLASSIFIED':
            continue
        print('  class %s known_to_gate=%s' % (k, in_vocabulary(k, gate_text)))
    return total, counts, unc


def main():
    report('latest-v5-normal', 'files/gate-out-latest-v5-normal.txt', 'files/check-structure-v5.sh')
    report('gor-v6-normal', 'files/gate-out-gor-v6-normal.txt', 'files/check-structure-v6.sh')
    total, counts, unc = classify_text(PREFIX + 'wibble: a rule this gate does not have\n')
    print('CLASSIFY synthetic total=%d unclassified=%d' % (total, len(unc)))


if __name__ == '__main__':
    main()
