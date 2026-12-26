#!/usr/bin/env python3
"""This packet's own check: no product source bytes, no product coordinate in the card text.

The desk's gates read the whole tree. A lab that opens one packet needs the same two answers about that packet, at the
moment it opens it, from the packet itself. So this check reads only the files beside it and prints what it read.

What it refuses, and it refuses by name:
  SOURCE_BYTES      a file in the packet whose extension is a product source extension. The base file travels on the
                    private channel; a packet that carries it has published the product and answered its own card.
  COORDINATE_TEXT   a product coordinate in SPEC.md, LANDING.txt or files/target.tsv: a product file name, a
                    `name.ext:line` locator, a comma-grouped byte count, or a hex token of seven or more characters.
  MANIFEST_MISSING  a file on disk with no manifest row, or a row whose bytes or digest do not match the disk.

The digests in MANIFEST.tsv are the packet's own files, so they are bridge objects and not coordinates: this check reads
the manifest for agreement and does not scan it for hex.
"""
import hashlib
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
SELF = pathlib.Path(__file__).resolve().name
CARD_TEXT = ('SPEC.md', 'LANDING.txt', 'files/target.tsv')
SOURCE_EXT = ('.js', '.mjs', '.ts', '.tsx', '.swift', '.py', '.rs', '.c', '.h', '.metal', '.kt', '.java')
# A packet's own harness is machinery, not product source. Named, so the exemption is a list and not a rule.
HARNESS = {'run.sh', 'MANIFEST.tsv', SELF}
COORDINATES = [
    ('product_file', re.compile(r'\b[A-Za-z][\w-]*\.(?:js|mjs|ts|tsx|swift|py|rs|c|h|metal)\b')),
    ('file_line', re.compile(r'\b[\w.-]+\.(?:js|mjs|ts|swift|py|rs|c|h|metal)\s*:\d+')),
    ('byte_count', re.compile(r'\b\d{1,3}(?:[.,]\d{3})+\b')),
    ('hex_token', re.compile(r'(?<![0-9A-Za-z])[0-9a-f]{7,40}(?![0-9A-Za-z])')),
]


def files():
    return [p for p in sorted(HERE.rglob('*')) if p.is_file()]


def main():
    bad = 0
    scanned = 0
    for p in files():
        rel = p.relative_to(HERE).as_posix()
        if rel in HARNESS or pathlib.Path(rel).name in HARNESS or rel == 'MANIFEST.tsv':
            continue
        scanned += 1
        if p.suffix.lower() in SOURCE_EXT:
            print('SOURCE_BYTES %s: a product source file in the packet (%d bytes)' % (rel, p.stat().st_size))
            bad += 1
    print('PACKET_SOURCE_BYTES files=%d harness=%d (%s) checked=%d violations=%d'
          % (len(files()), len(HARNESS), ', '.join(sorted(HARNESS)), scanned, bad))

    rows = {}
    manifest = HERE / 'MANIFEST.tsv'
    for ln in manifest.read_text().split('\n'):
        f = ln.split('\t')
        if len(f) >= 3 and f[0] and not f[0].startswith('#'):
            rows[f[0]] = (f[1], f[2])
    for rel, (nbytes, digest) in rows.items():
        if rel.startswith('files/') or rel in HARNESS:
            target = HERE / rel
            if not target.exists():
                if nbytes == '-' and digest == '-':
                    continue
                print('MANIFEST_MISSING %s: listed as present, absent from disk' % rel)
                bad += 1
                continue
            b = target.read_bytes()
            if str(len(b)) != nbytes or hashlib.sha256(b).hexdigest() != digest:
                print('MANIFEST_MISMATCH %s live=%d/%s manifest=%s/%s'
                      % (rel, len(b), hashlib.sha256(b).hexdigest()[:12], nbytes, digest[:12]))
                bad += 1
    listed = set(rows)
    for p in files():
        rel = p.relative_to(HERE).as_posix()
        if rel != 'MANIFEST.tsv' and rel not in listed:
            print('MANIFEST_MISSING %s: on disk, no manifest row' % rel)
            bad += 1
    print('PACKET_MANIFEST_ROWS rows=%d checked=%d' % (len(rows), len(listed)))

    text_hits = 0
    for rel in CARD_TEXT:
        p = HERE / rel
        if not p.exists():
            print('CARD_TEXT_MISSING %s' % rel)
            bad += 1
            continue
        for i, line in enumerate(p.read_text().split('\n'), 1):
            for name, pat in COORDINATES:
                for m in pat.finditer(line):
                    print('COORDINATE_TEXT %s:%d %s %r' % (rel, i, name, m.group(0)))
                    text_hits += 1
                    bad += 1
    print('PACKET_COORDINATES text_files=%d violations=%d' % (len(CARD_TEXT), text_hits))

    if bad:
        print('PACKET_CHECK_RED violations=%d' % bad)
        return 1
    print('PACKET_CHECK_OK violations=0 files=%d' % len(files()))
    return 0


if __name__ == '__main__':
    sys.exit(main())
