#!/usr/bin/env python3
"""The column table in docs/DISPATCH-COLUMNS.md is GENERATED from the header row, and this tool is the only writer.

Main, 2026-12-31: "regenerate the column table in DISPATCH-COLUMNS.md from the header row itself, so the document
cannot drift again without a push showing it. Do not delete or rename any column."

Why a generated block rather than a sentence: a prose ordinal ("column 24 is writer") is a claim nothing checks, and
the ledger's columns move by appending - returned_at was appended at 26 without anyone renumbering the prose. A table
between two markers, written by a tool that reads the header, cannot disagree with the file it describes: if it does,
`--check` is red and the push that moved the column carries the correction.

Usage:
  tools/dispatch-columns.py --write     rewrite the block from docs/DISPATCH.tsv's header
  tools/dispatch-columns.py             --check (default): is the block what the header says?
Exit 0 when the block matches the header, 1 when it does not, 2 when an input is missing.
"""
from __future__ import annotations

import sys

DOC = 'docs/DISPATCH-COLUMNS.md'
TSV = 'docs/DISPATCH.tsv'
BEGIN = '<!-- BEGIN GENERATED COLUMNS - written by tools/dispatch-columns.py, never by hand -->'
END = '<!-- END GENERATED COLUMNS -->'


def header():
    with open(TSV, encoding='utf-8', newline='') as fh:
        line = fh.readline().rstrip('\n').rstrip('\r')
    names = [c.strip() for c in line.split('\t')]
    if not names or not names[0]:
        raise SystemExit('DISPATCH_COLUMNS_NO_HEADER %s has no header row' % TSV)
    return names


def block(names):
    out = [BEGIN, '', '| # | column |', '| --- | --- |']
    for i, name in enumerate(names, 1):
        out.append('| %d | `%s` |' % (i, name))
    out.append('')
    out.append('%d columns, numbered from the header row of `%s`. The row that appended a column appends its row '
               'here in the same commit; `tools/dispatch-columns.py --check` is what makes that true.' % (len(names), TSV))
    out.append(END)
    return '\n'.join(out)


def read_doc():
    try:
        return open(DOC, encoding='utf-8').read()
    except OSError as exc:
        raise SystemExit('DISPATCH_COLUMNS_NO_DOC %s: %s' % (DOC, exc))


def replace(text, new_block):
    if BEGIN not in text or END not in text:
        return None
    head = text[:text.index(BEGIN)]
    tail = text[text.index(END) + len(END):]
    return head + new_block + tail


def main(argv):
    names = header()
    want = block(names)
    text = read_doc()
    have = replace(text, want)

    if '--write' in argv:
        if have is None:
            # No block yet: put it after the first heading line so the document opens with its own table.
            lines = text.split('\n')
            at = next((i for i, l in enumerate(lines) if l.startswith('# ')), -1)
            if at < 0:
                print('DISPATCH_COLUMNS_NO_ANCHOR %s has no heading to put the table under' % DOC)
                return 2
            have = '\n'.join(lines[:at + 1] + ['', want, ''] + lines[at + 1:])
        open(DOC, 'w', encoding='utf-8').write(have)
        print('DISPATCH_COLUMNS_WRITTEN columns=%d doc=%s' % (len(names), DOC))
        return 0

    if have is None:
        print('DISPATCH_COLUMNS_MISSING %s carries no generated block: run tools/dispatch-columns.py --write, and '
              'the table it writes is read from %s rather than typed' % (DOC, TSV))
        return 1
    if have != text:
        stale = [n for i, n in enumerate(names, 1) if '| %d | `%s` |' % (i, n) not in text]
        print('DISPATCH_COLUMNS_STALE columns=%d not_in_the_doc=%s - the header and the table disagree, so the '
              'document describes a ledger that is not this one' % (len(names), ','.join(stale) or 'ordinals moved'))
        return 1
    print('DISPATCH_COLUMNS_OK columns=%d doc=%s - the table is the header row, and the tool that writes it is the '
          'tool that checks it' % (len(names), DOC))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
