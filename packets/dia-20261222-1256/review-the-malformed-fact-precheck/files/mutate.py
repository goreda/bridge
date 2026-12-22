#!/usr/bin/env python3
"""The five arms of review-the-malformed-fact-precheck as one-field edits of a verdict.

usage: mutate.py <arm> <verdict>
"""
import sys


def main(argv):
    if len(argv) != 3:
        print('usage: mutate.py <arm> <verdict>', file=sys.stderr)
        return 2
    arm, path = argv[1], argv[2]
    lines = [l for l in open(path, encoding='utf-8').read().split('\n') if l.strip()]
    out, touched = [], 0
    for line in lines:
        q = line.split()[0]
        if arm == 'arm1' and q == 'Q3':
            touched += 1
            continue
        if arm == 'arm2' and q == 'Q2':
            line = line.replace('answer=unclear', 'answer=yes')
            touched += 1
        elif arm == 'arm3' and q == 'Q4':
            line = ' '.join(t if not t.startswith('names=') else 'names=' for t in line.split())
            touched += 1
        elif arm == 'arm4' and q == 'Q1':
            line = ' '.join(t if not t.startswith('note=') else 'note=' for t in line.split())
            touched += 1
        elif arm == 'arm5' and q == 'Q2':
            line = line.replace('answer=unclear', 'answer=unclear answer=unclear')
            touched += 1
        out.append(line)
    if not touched:
        print('the verdict carries no block this arm edits', file=sys.stderr)
        return 1
    sys.stdout.write('\n'.join(out) + '\n')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
