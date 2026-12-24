#!/usr/bin/env python3
"""Count private product coordinates written into the bridge's own desk records.

The bridge is public and its desk records are a work list, not an archive: a line says whose card it is, which tree it
targets and what state it is in. It does not say which file the private tree grew, which revision it was cut against, or
what the file's bytes hash to (main, 2026-12-24).

This gate COUNTS. It prints one line per hit and a totals line, and exits 0. It does not fail the run: the day it was
written the nine-record set carried about 1350 hits, and turning that red would stop every delivery for a migration that
is its own piece of work. It is here so the size of the class is visible on every precut until the migration lands.

Exempt: the bridge's own packet stamps and packet pins under `packets/` - `packets/dia-20261217-1620/in2-226-r2` is a
pointer to a bridge directory, not a coordinate of the private tree - and any hex token that names an object in this repo
(`git cat-file -t`), because that is a bridge pin written in a queue row rather than a digest of the private tree.

A gate limits its count to what it actually measured. A gate that over-counts is as wrong as one that under-counts
Before a pattern is kept, its false positives are read first - a clock stamp and a packet-document anchor were the
first two. Two corrections came from intake against the first version: 846 of its sha hits were this repo's own
commits, now exempt through `git cat-file -t`, and the extension-less `Symbol :123` shape was invisible to it.

The card's private names are a class this gate was blind to: on 2026-12-24 a re-cut still carried three enum case names
in its SPEC after every path, line and hex had been removed (intake, 2026-12-24). Three shapes were read against their
false positives before one was kept. A run of three or more comma-separated bare words was rejected: 60 desk hits, and
the ones read were ordinary English (`fidelity, refusal, rollback`; `count, content, full`), so it cannot tell a case
name from prose. A backticked bare word was rejected for the same reason at scale (1202 hits: `open`, `evidence`, a hex
pin). A bare camelCase token was kept (`code_case`): the shape is a product symbol and nothing else, 1425 desk hits and
12 in the packets' own SPEC/README, and those are the class the rule forbids in a public half. A lower-case case name
(`nomem`, `nospc`, `flushed`) has no shape of its own - `flushed` is an English word - so this gate cannot catch that
one, and the desk holds the card's private name list and scans the packet's public half against it before every cut.

The packet section counts symbol lines, not names: a line that names a product symbol at all. Three shapes, each read
against its false positives first: a bare camelCase token; a dotted code value (`.unsupported`, in backticks or not),
which no ordinary sentence carries; and a backticked bare identifier (`make`, `LabSwrCode`). The packet's own file names
(`run.sh`, `files/check.py`) are exempt, since a card naming its own packet is not a coordinate of the private tree. A
card may call itself clean only when this section reports zero for it (main, 2026-12-24).
"""
import re
import subprocess
import sys
from pathlib import Path

try:
    import git_depth
except ImportError:  # run from another directory: the module sits beside this file
    import os as _os, sys as _sys
    _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
    import git_depth


ROOT = Path(__file__).resolve().parent.parent
FILES = [
    'docs/DISPATCH.tsv',
    'QUEUE-1NS.md',
    'QUEUE-IN2TINCT.md',
    'QUEUE-1NSTINCT.md',
    'QUEUE.md',
    'RETURNS-1NS.md',
    'RETURNS-IN2TINCT.md',
    'LAB-BOARD.md',
    'INBOX-1NS.md',
    'INBOX-IN2TINCT.md',
]

# 2026-12-24: the lookarounds were hex-only, so `embeddedfonts` matched as the hex token `beddedf` and every dated packet
# name matched as `20261210`. A hex token is now bounded by non-alphanumerics, and a bare date is not a revision: the
# date shape is excluded after the match, because a queue row legitimately names the day a card was cut.
HEX = re.compile(r'(?<![0-9A-Za-z])[0-9a-f]{7,40}(?![0-9A-Za-z])')
DATE = re.compile(r'^(?:19|20)\d{6}$')
# 2026-12-24: the extension list was the product's language, not the product's files. A product .js, .ts, .py, .rs, .c,
# .h, .metal, .json or .sh path is the same coordinate as a .swift one and was invisible to this gate. Widened after a
# desk scan found the class; the false positives were read first - a bridge file name (run.sh, check.py) is exempt
# through BRIDGE_NAMES and the packet paths below, and a bare `settings.json` in prose is not counted because the
# pattern requires a name with a letter before the dot.
PRODUCT_FILE = re.compile(r'\b[A-Za-z][\w-]*\.(?:swift|mjs|mts|kt|java|mm|cpp|cc|js|ts|py|rs|c|h|metal|json|sh)\b')
FILE_LINE = re.compile(r'\b[\w.-]+\.(?:swift|mjs|mts|js|ts|py|rs|c|h|metal)\s*:\d+')
# A product symbol and a line number, extension optional: `Checker :15-32`, `PumpStats :7`. The space before the
# colon is required: without it the pattern counts clock stamps (`Dispatch21:05`) and packet-document anchors
# (`SPEC:15`, `README:74`). Checked against its own false positives before it was kept (intake, 2026-12-24). The two patterns above
# both require a file extension, so this shape was invisible to the first version of this gate (intake, 2026-12-24).
SYMBOL_LINE = re.compile(r'\b[A-Z][A-Za-z0-9_]+\s+:\d+(?:-\d+)?')
# A bare product symbol in public prose: camelCase, no path and no line. A lower-case case name has no shape of its
# own and is caught by the desk's private name list instead (see the docstring).
CODE_CASE = re.compile(r'\b[a-z][a-z0-9]*[A-Z][A-Za-z0-9]*\b')
# Platform names are not product symbols: `macOS` was counted 1000+ times and is the operating system the whole
# queue is written about. The allowlist is deliberately short and names only spellings that cannot be a case name.
PLATFORMS = {'macOS', 'iOS', 'iPadOS', 'watchOS', 'tvOS', 'macCatalyst', 'GitHub'}
# A dotted code value: `.unsupported`, `.ok`, in backticks or bare. The lookbehind keeps `x.swift`, `files/check.py`
# and `packets/a` out; a backtick before the dot does not, because a backticked code value is the shape that leaked.
DOT_VALUE = re.compile(r'(?<![\w./-])\.[a-z][A-Za-z0-9]{1,}')
BACKTICKED = re.compile(r'`([^`\s]+)`')
# 2026-12-24: a product-file hit is exempt when the same basename is a file this repository carries - `promotable.py`
# and `verify-croupier.py` are the desk's own tools, and counting them made the queue look dirtier than it is. The test is
# the same one the hex tokens use: does this name take a reader into the private tree, or into this one? A bare file name
# in prose is deliberately NOT counted either way: a name without a path does not take a reader to a location.
BRIDGE_FILES = {p.name for p in ROOT.rglob('*') if p.is_file() and '.git' not in p.parts}

BRIDGE_NAMES = {'run.sh', 'check.py', 'mutate.py', 'pins.tsv', 'arms.tsv', 'claim-fields.txt', 'dependencies.txt',
                'receipt.txt', 'SECRET-SCAN.txt', 'capture-shape.txt', 'SPEC.md', 'README.md', 'MANIFEST.tsv'}
BARE_IDENT = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')
SOURCES_PATH = re.compile(r'\bSources/[\w./-]+')
PACKET = re.compile(r'packets/[\w./-]+')
PACKET_STAMP = re.compile(r'dia-\d{8}-\d{4}')
# Files the bridge itself carries: a `TASK.md:3` is a pointer into a packet, not a coordinate of the private tree.
BRIDGE_FILE = re.compile(r'\b(?:TASK|MANIFEST|README|DESK-CHECK|SPEC|DESK-RULES)\.(?:md|tsv)\s*:\d+(?:-\d+)?')
# Columns of docs/DISPATCH.tsv that are bridge bookkeeping (commits, stamps, owners) rather than a written claim.
TSV_PROSE = {5, 6, 7}  # status, verdict_source, return_kind


def masked(line):
    """The line with every `packets/...` path and packet stamp blanked, so bridge pointers are not counted."""
    line = BRIDGE_FILE.sub(lambda m: ' ' * len(m.group(0)), line)
    return PACKET_STAMP.sub(lambda m: ' ' * len(m.group(0)), PACKET.sub(lambda m: ' ' * len(m.group(0)), line))


def scan_text(name, line):
    """A .tsv row is bookkeeping; only its prose columns can carry a coordinate. A .md line is prose throughout."""
    if not name.endswith('.tsv'):
        return line
    cells = line.split('\t')
    return ' '.join(c for n, c in enumerate(cells) if n in TSV_PROSE)


_OBJECT = {}


def is_bridge_object(token):
    """True when the token names an object in this repo - the bridge's own packet pins and commits are not coordinates."""
    if token not in _OBJECT:
        _OBJECT[token] = subprocess.run(['git', 'cat-file', '-t', token], cwd=str(ROOT),
                                        capture_output=True).returncode == 0
    return _OBJECT[token]


def hits(line):
    m = masked(line)
    shas = [s for s in HEX.findall(m) if not DATE.match(s) and not is_bridge_object(s)]
    return {
        'product_sha': shas,
        'product_file': [f for f in PRODUCT_FILE.findall(m) if f not in BRIDGE_FILES],
        'file_line': FILE_LINE.findall(m),
        'symbol_line': SYMBOL_LINE.findall(m),
        'sources_path': SOURCES_PATH.findall(m),
        'code_case': [c for c in CODE_CASE.findall(m) if c not in PLATFORMS],
    }


def packets():
    """The cards' public half: `packets/*/SPEC.md` and `packets/*/README.md` carry a claim, not a coordinate.

    Only `code_case` is counted here. The five coordinate patterns above predate rule 196 in the older packets, and
    counting them here would add a migration's worth of noise to a number that is about names (see the docstring).
    """
    files = sorted(ROOT.glob('packets/*/SPEC.md')) + sorted(ROOT.glob('packets/*/README.md'))
    total = sym_total = 0
    for path in files:
        for n, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            m = masked(line)
            found = CODE_CASE.findall(m)
            values = DOT_VALUE.findall(m)
            idents = [t for t in BACKTICKED.findall(m)
                      if t not in BRIDGE_NAMES and not t.endswith(tuple(BRIDGE_NAMES)) and BARE_IDENT.fullmatch(t)]
            symbols = len(found) + len(values) + len(idents)
            if not symbols:
                continue
            total += len(found)
            sym_total += symbols
            print('PUBLIC_COORDINATES_PACKET %s:%d code_case=%d code_value=%d backticked_ident=%d %s'
                  % (path.relative_to(ROOT), n, len(found), len(values), len(idents),
                     ','.join((found + values + idents)[:4])))
    print('PUBLIC_COORDINATES_PACKETS files=%d code_case=%d symbol_lines=%d' % (len(files), total, sym_total))
    return 0


def main():
    _refused = git_depth.refuse_if_shallow("check-public-coordinates")
    if _refused:
        return _refused
    totals = {'product_sha': 0, 'product_file': 0, 'file_line': 0, 'symbol_line': 0, 'sources_path': 0,
              'code_case': 0}
    red_lines = 0
    for name in FILES:
        path = ROOT / name
        if not path.is_file():
            continue
        for n, line in enumerate(path.read_text(encoding='utf-8').split('\n'), 1):
            h = hits(scan_text(name, line))
            if not any(h.values()):
                continue
            red_lines += 1
            found = ', '.join('%s=%d' % (k, len(v)) for k, v in h.items() if v)
            print('PUBLIC_COORDINATES %s:%d %s' % (name, n, found))
            for k, v in h.items():
                totals[k] += len(v)
    print('PUBLIC_COORDINATES_TOTALS lines=%d product_sha=%d product_file=%d file_line=%d symbol_line=%d sources_path=%d files=%d code_case=%d'
          % (red_lines, totals['product_sha'], totals['product_file'], totals['file_line'],
             totals['symbol_line'], totals['sources_path'], len(FILES), totals['code_case']))
    return packets()



if __name__ == '__main__':
    sys.exit(main())
