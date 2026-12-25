#!/usr/bin/env python3
"""A packet's MANIFEST.tsv describes its own bytes, or the packet is not a packet.

Usage: tools/check-packet-manifest.py <packet-dir> [...]

For every row: the file exists, its byte count equals the row's, and its sha256 equals the row's. Every file in the
packet except MANIFEST.tsv itself must have a row. A packet that was edited after its manifest was written fails here,
which is the only way a reader can tell that the bytes on the bridge are the bytes the card was cut from.
"""
import hashlib
import pathlib
import sys

def check(packet: pathlib.Path) -> int:
    man = packet / 'MANIFEST.tsv'
    if not man.is_file():
        print('PACKET_MANIFEST_FAIL %s no MANIFEST.tsv' % packet)
        return 1
    rows = [l.rstrip('\n').split('\t') for l in man.read_text(encoding='utf-8').splitlines() if l.strip()]
    if not rows or rows[0] != ['path', 'bytes', 'sha256', 'role']:
        print('PACKET_MANIFEST_FAIL %s bad header %r' % (packet, rows[0] if rows else None))
        return 1
    bad = 0
    listed = set()
    for row in rows[1:]:
        if len(row) < 4:
            print('BAD_ROW %s %r' % (packet, row)); bad += 1; continue
        rel, size, digest = row[0], row[1], row[2]
        listed.add(rel)
        f = packet / rel
        if not f.is_file():
            print('MISSING %s' % rel); bad += 1; continue
        b = f.read_bytes()
        got = hashlib.sha256(b).hexdigest()
        if str(len(b)) != size or got != digest:
            print('MISMATCH %s live=%d/%s manifest=%s/%s' % (rel, len(b), got[:12], size, digest[:12]))
            bad += 1
    for f in sorted(p for p in packet.rglob('*') if p.is_file()):
        rel = str(f.relative_to(packet))
        if rel != 'MANIFEST.tsv' and rel not in listed:
            print('UNLISTED %s' % rel); bad += 1
    if bad:
        print('PACKET_MANIFEST_FAIL %s bad=%d rows=%d' % (packet, bad, len(rows) - 1))
        return 1
    print('PACKET_MANIFEST_OK %s rows=%d' % (packet, len(rows) - 1))
    return 0

rc = 0
# An argument this gate does not understand is refused, never interpreted (rule 17, main 2026-12-23 13:09).
_bad = [a for a in sys.argv[1:] if a.startswith("--")]
if _bad:
    print("BAD_ARG %s: this gate takes no flags and does not understand %s, so it did not run"
          % (__file__.rsplit("/", 1)[-1], ", ".join(_bad)))
    sys.exit(2)
_packets = 0
for arg in sys.argv[1:]:
    _packets += 1
    rc |= check(pathlib.Path(arg))
if _packets == 0:
    # 2026-12-25 (main): with no argument this gate printed nothing and exited 0, so "no packet in scope" and
    # "every packet clean" were the same output. The empty scope is named with its count, the way
    # PACKET_BASE_NO_CUT and PACKET_NO_BASE_BYTES_NOTHING already are.
    print("PACKET_MANIFEST_OK packets=0 rows=0 (no packet in scope: this gate takes packet directories as arguments)")
sys.exit(rc)
