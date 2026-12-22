#!/usr/bin/env python3
"""The eight arms of implement-the-admission-table-refuses-malformed-facts as single edits.

usage: mutate.py <arm> <packet dir> <work dir> [capture]
Builds a packet-shaped copy in <work dir> with one edit applied, and prints the capture to measure. A capture arm edits the
capture (the one given, or the packet's own after.txt); a table arm edits the table in the copy; the spec arm edits the
SPEC in the copy.
"""
import pathlib
import shutil
import sys

CAPTURE_ARMS = {'arm1', 'arm2', 'arm3', 'arm4', 'arm8'}
TABLE_ARMS = {'arm5', 'arm6'}
SPEC_ARMS = {'arm7'}


def build(packet, work):
    work = pathlib.Path(work)
    (work / 'files').mkdir(parents=True, exist_ok=True)
    shutil.copyfile(packet / 'SPEC.md', work / 'SPEC.md')
    shutil.copyfile(packet / 'files' / 'check.py', work / 'files' / 'check.py')
    shutil.copyfile(packet / 'files' / 'table.tsv', work / 'files' / 'table.tsv')
    return work


def main(argv):
    if len(argv) < 4:
        print('usage: mutate.py <arm> <packet dir> <work dir> [capture]', file=sys.stderr)
        return 2
    arm, packet, work = argv[1], pathlib.Path(argv[2]), argv[3]
    source = pathlib.Path(argv[4]) if len(argv) > 4 else packet / 'files' / 'fixtures' / 'after.txt'
    w = build(packet, work)
    capture = w / 'capture.txt'
    if arm == 'arm8':
        capture.write_text('', encoding='utf-8')
        print(capture)
        return 0
    if arm in CAPTURE_ARMS:
        text = source.read_text(encoding='utf-8')
        out, touched = [], 0
        for line in text.split('\n'):
            if arm == 'arm1' and line.startswith('ROW id=R5 '):
                line = line.replace('rule=video-codec-not-admitted', 'rule=container-not-admitted')
                touched += 1
            elif arm == 'arm2' and line.startswith('ROW id=R3 '):
                line = line.replace('rule=admitted', 'rule=admitted rule=admitted')
                touched += 1
            elif arm == 'arm3' and line.startswith('EVIDENCE rows='):
                line = 'EVIDENCE rows=18'
                touched += 1
            elif arm == 'arm4' and line.startswith('ROW id=R6 '):
                line = line.replace('id=R6', 'id=R99')
                touched += 1
            out.append(line)
        if not touched:
            print('the capture carries no row this arm edits', file=sys.stderr)
            return 1
        capture.write_text('\n'.join(out), encoding='utf-8')
        print(capture)
        return 0
    if arm in TABLE_ARMS:
        table = w / 'files' / 'table.tsv'
        lines = table.read_text(encoding='utf-8').split('\n')
        head = lines[0].split('\t')
        out, touched = [lines[0]], 0
        for line in lines[1:]:
            cells = line.split('\t')
            if not cells or len(cells) != len(head):
                out.append(line)
                continue
            row = dict(zip(head, cells))
            if arm == 'arm5' and row['row'] == 'R5':
                row['status'] = 'missing'
                touched += 1
            elif arm == 'arm6' and row['row'] == 'R7':
                row['videoCount'] = '2'
                row['audioCount'] = '0'
                row['audioCodec'] = '-'
                touched += 1
            out.append('\t'.join(row[k] for k in head))
        if not touched:
            print('the table carries no row this arm edits', file=sys.stderr)
            return 1
        table.write_text('\n'.join(out), encoding='utf-8')
        if arm == 'arm5':
            # the SPEC's counts follow the table, so the flipped mark is measured by the mark's own rule and not by the counts
            spec = w / 'SPEC.md'
            spec.write_text(spec.read_text(encoding='utf-8').replace('rows=19 today=11 missing=8', 'rows=19 today=10 missing=9'),
                            encoding='utf-8')
        capture.write_text(source.read_text(encoding='utf-8'), encoding='utf-8')
        print(capture)
        return 0
    if arm in SPEC_ARMS:
        spec = w / 'SPEC.md'
        text = spec.read_text(encoding='utf-8')
        edited = text.replace('rows=19 today=11 missing=8', 'rows=20 today=12 missing=8')
        if edited == text:
            print('the SPEC carries no counts line this arm edits', file=sys.stderr)
            return 1
        spec.write_text(edited, encoding='utf-8')
        capture.write_text(source.read_text(encoding='utf-8'), encoding='utf-8')
        print(capture)
        return 0
    print('unknown arm %s' % arm, file=sys.stderr)
    return 2


if __name__ == '__main__':
    sys.exit(main(sys.argv))
