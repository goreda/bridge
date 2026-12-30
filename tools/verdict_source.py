"""One resolver for a verdict_source cell.

Main, 2026-12-26 22:07: two tools that read the same field must read it with the same resolver, and the field is
cited by row, not by line - 90 of 144 line citations had already drifted, because a line number is a coordinate of
a file's layout and the layout moves when the file above it is edited.

The cell is one of:
  a named source            `peer record <stamp>`, `desk run <time>`, `private ledger <id>#<n>`, `measured <date> <time>`
  a row citation            `FILE, card <card>[, <cell> cell]` - resolves by finding the card's row
  a line citation           `FILE:<line>` where that line names the card (kept for the cells already written)

A cell may carry a citation and then a sentence about it: `FILE, card <card>; landed per the ...`. The rule, written
on main's word 2026-12-27: try the WHOLE cell first; only if that fails, take the part before the first semicolon; and
if the part after it resolves as a citation too, the cell carries two citations and `resolve` says so instead of
silently taking the first. The test is not "is there a semicolon" - a semicolon is how a sentence follows a citation -
it is whether the text after it is prose or another citation. Measured when the rule was written: 21 cells carry a
semicolon, 0 of their tails look like a citation or resolve on their own.

`resolve` answers (ok, why, lineno). lineno is the 1-based line of the card's row for a row citation, so a caller
that reads the cited text (the round gate's echo test) reads the same line the citation names.
"""
import pathlib
import re

# A peer reference carries the date and the ordinal of the message in that minute: `peer record 2026-12-20T03:47 #1`
# (ops's patch 0032, 2026-12-25). The old shape - minute only - is still accepted, because the rows that carried it
# were not wrong when they were written.
PEER_SOURCE = re.compile(r'^(peer record|desk run) (\d{4}-\d{2}-\d{2}T)?\d{2}:\d{2}(:\d{2})?( #\d+)?$')
# Rule 184 (main, 2026-12-22 21:45): a row whose evidence lives in the private ledger says so in verdict_source and
# carries the same reference in its status.
PRIVATE_SRC = re.compile(r'^private ledger ([a-z0-9-]+)#(\d+)$')
# A named measurement says what was measured and when, and no path anywhere in the cell.
# A named measurement is decided by POSITION, not by which characters it is allowed to hold (main, 2026-12-27):
# it opens with a keyword, and a date follows the keyword before any path or file:line marker. After that date the cell
# is free to carry paths and line numbers, because in these cells a path IS the evidence: the lab's cells read
# `witnessed by the <lane>'s read, <date> <time>: <path>:<line> names the mechanism`. A cell that goes straight from
# the keyword to a path is a cloak - `witnessed by <path>:<line>` - because then the keyword points at the path and
# there is no measurement in it. No real product path is written here; the bridge carries none. The whole cell is accepted; the semicolon rule does not
# split it, since these cells carry `; ` inside their evidence.
# 2026-12-30 (main): the ISO `T` separator was refused. `\b` after the day fails between `30` and `T`, both are word
# characters, so `peer record 2026-12-30T23:30 ...` matched neither DATE nor CLOCK and a valid citation read as prose.
# The fix is not a case for `T`: it is the whole family of ISO 8601 stamps, matched as one token and bounded by
# lookarounds instead of word boundaries. Measured before the change, on the five strings in
# tools/test-verdict-source-stamps.py: the space form passed, the T form was refused, and so was every offset form.
STAMP = re.compile(r'\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}(?::\d{2}(?:\.\d+)?)?(?:Z|[+-]\d{2}:?\d{2})?')
DATE = re.compile(r'(?<!\d)\d{4}-\d{2}-\d{2}(?!\d)')
# A clock time is the other way the table says when: `peer record 13:09:10 (isolated run 13:10:30)`, `desk run 22:08`.
CLOCK = re.compile(r'(?<!\d)\d{2}:\d{2}(?::\d{2})?(?!\d)')
FILE_LINE = re.compile(r'\.\w{1,6}:\d')


class _NamedMeasurement:
    """A measurement that says when it was taken before it says where it looked."""

    KEYWORD = re.compile(r'^(measured|desk run|peer record|witnessed by)\b')

    def match(self, src):
        m = self.KEYWORD.match(src or '')
        if not m:
            return None
        rest = src[m.end():]
        cut = rest.find('/')
        if cut < 0:
            cut = len(rest)
        fl = FILE_LINE.search(rest)
        if fl and fl.start() < cut:
            cut = fl.start()
        when = STAMP.search(rest)
        if when is None or when.start() >= cut:
            when = DATE.search(rest)
        if when is None or when.start() >= cut:
            when = CLOCK.search(rest)
        return when if when and when.start() < cut else None


NAMED_MEASUREMENT = _NamedMeasurement()

# The named-source shapes a cell may use. They live here so that a caller cannot be stricter than the resolver it
# calls: main, 2026-12-27 - a gate that passed an empty list to `resolve` accepted only a `<file>:<line>` or a
# self-referencing row, so a cell saying `measured <date> <time>` could never resolve in it while it resolved in the
# sibling gate that passed the three patterns. A gate is not allowed to be stricter than the resolver it calls.
NAMED_SOURCES = (PEER_SOURCE, NAMED_MEASUREMENT, PRIVATE_SRC)

NAMED_ROW = re.compile(r'^(\S+\.(?:md|tsv)),\s*card\s+(\S+)(?:,\s*([A-Za-z][A-Za-z -]*?)\s+cell)?$')


def named_row(src, card, root):
    """(ok, why, lineno) for a row citation, or None when the cell is not one."""
    m = NAMED_ROW.match(src)
    if not m:
        return None
    name, row_card, cell = m.group(1), m.group(2), (m.group(3) or '').strip()
    path = root / name
    if not path.is_file():
        return False, 'the file %s does not exist in this tree' % name, None
    lines = path.read_text(encoding='utf-8').split('\n')
    if name.endswith('.tsv'):
        # a tsv row is `card<TAB>...`: the card is the first field, with or without backticks
        for i, l in enumerate(lines, 1):
            if l.split('\t')[0].strip().strip('`') == row_card:
                if row_card != card:
                    return False, 'the citation names card %s, not this row\'s card %s' % (row_card, card), None
                return True, 'a named row', i
        return False, '%s carries no row for %s' % (name, row_card), None
    head = None
    for l in lines:
        if l.startswith('|') and 'card' in l:
            head = [c.strip().strip('`') for c in l.strip().strip('|').split('|')]
            break
    if head is None:
        return False, '%s carries no table with a card column' % name, None
    if row_card != card:
        return False, 'the citation names card %s, not this row\'s card %s' % (row_card, card), None
    if cell and cell not in head:
        return False, '%s has no cell named %r (its cells: %s)' % (name, cell, ', '.join(head)), None
    row_re = re.compile(r'^\|\s*`?%s`?\s*\|' % re.escape(row_card))
    for i, l in enumerate(lines, 1):
        if row_re.match(l):
            return True, 'a named row', i
    return False, '%s carries no row for %s' % (name, row_card), None


def resolve(src, card, root, named_patterns=None):
    """(ok, why, lineno). named_patterns default to NAMED_SOURCES; a caller may add its own, not take them away."""
    if named_patterns is None:
        named_patterns = NAMED_SOURCES
    src = (src or '').strip()
    ok, why, line = _resolve_one(src, card, root, named_patterns)
    if ok or ';' not in src:
        return ok, why, line
    head, _, tail = src.partition(';')
    head, tail = head.strip(), tail.strip()
    if not head:
        return ok, why, line
    hok, hwhy, hline = _resolve_one(head, card, root, named_patterns)
    if not hok:
        return ok, why, line
    if tail and _resolve_one(tail, card, root, named_patterns)[0]:
        return False, ('the cell carries two citations - the part before the semicolon and the part after it both '
                       'resolve - and a gate that reads one cell must not take the first silently'), None
    return hok, hwhy, hline


def _resolve_one(src, card, root, named_patterns=None):
    """One citation, with no semicolon handling: the body of the resolver."""
    if named_patterns is None:
        named_patterns = NAMED_SOURCES
    src = (src or '').strip()
    for p in named_patterns:
        if p.match(src):
            return True, 'a named source', None
    nr = named_row(src, card, root)
    if nr is not None:
        return nr
    if ':' not in src or not src.rpartition(':')[2].isdigit():
        return False, ('it is not a citation: expected <file>:<line> that resolves, a row citation '
                       '(<file>, card <card>), or a named measurement'), None
    name, _, num = src.rpartition(':')
    path = pathlib.Path(root) / name
    if not path.is_file():
        return False, 'the file %s does not exist in this tree' % name, None
    lines = path.read_text(encoding='utf-8').splitlines()
    idx = int(num) - 1
    if idx < 0 or idx >= len(lines):
        return False, '%s has %d lines, so line %s is not there' % (name, len(lines), num), None
    if card not in lines[idx]:
        return False, '%s:%s does not name this card' % (name, num), None
    return True, 'a citation that resolves', idx + 1
