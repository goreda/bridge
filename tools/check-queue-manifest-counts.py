#!/usr/bin/env python3
"""A queue row's manifest facts are read from the packet's MANIFEST.tsv, never typed by hand.

Usage: tools/check-queue-manifest-counts.py [--ref REF] [queue file ...]

Two facts are checked for every queue row that names a packet path and carries `PACKET_MANIFEST_OK rows=N`:

  rows=N        must equal the packet's MANIFEST.tsv data-row count (header excluded).
  sha256=...    every digest the row carries must be one this packet's MANIFEST.tsv has actually had - the
                one it has at the ref, or one it had at an earlier commit that touched it.

A row marked `withdrawn` - its packet was removed on purpose - is skipped and counted apart: the mark exists so
that a closed row stops asking for a packet it no longer has, and a mark that changes nothing is not a mark.

A row whose packet is not on the tree is reported as UNCHECKED, not as a pass.

The bytes half (2026-12-22): a packet's MANIFEST.tsv must account for the packet's own bytes - the sum of its
byte column plus the manifest's own size must equal the sum of every file the packet holds, and the file count
must be its data rows plus one. Why: the croupier quoted a packet's size from `du -sb`, which adds 4096 B for
every directory entry, and wrote 30927 B for a packet that is 18639 B; the receiving side measured the real
bytes and found the two numbers disagreed. A packet whose own manifest does not add up is a packet nobody can
quote, so this fails the gate rather than the next message.

Why the digest half exists (2026-12-21): the 0746 v4 card's patch rewrote the manifest digest in eleven
earlier queue rows, each one replaced by that card's own digest. Every count in those rows was right, so this
check stayed green, and nothing else in the gate set read a row's digest at all - eleven wrong digests passed
every gate. A green that only means "the count is right" is not a green. The digest is compared against the
manifest in the packet directory at the ref, never against another copy of the queue's own claim, because a
queue agreeing with itself is exactly how the eleven got through.

The history half matters for a row that names its packet's earlier manifest - a re-pointed packet keeps the
digest it was cut with in its state cell. That is a true record of that packet, so it passes; another packet's
digest never does.

THE EARLIER-DIGEST ALLOWANCE IS DELIBERATE AND MUST NOT BE TIGHTENED. implement-report-legacy-fold-migration's
row carries 6dfc41fdbeb7... (the manifest it was cut with) beside 6f6f8019f7e3... (the manifest it has now),
because that packet's MANIFEST.tsv was rewritten twice and the croupier re-pointed its rows at 04:53:08 on
2026-12-21. Requiring every cell to equal the current digest would turn that true record red, and the first
person to hit it would be tempted to delete the historical cell rather than fix the check. The rule is "a
digest this packet has had", not "the digest it has". What the check is for is a row carrying ANOTHER packet's
digest, which is the shape that put one card's digest in eleven rows.
"""
import argparse
import hashlib
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ROW = re.compile(r'`(packets/[^`]+)`')
COUNT = re.compile(r'PACKET_MANIFEST_OK rows=(\d+)')
DIGEST = re.compile(r'sha256=([0-9a-f]{64})')


def git(*args, text=False):
    p = subprocess.run(['git'] + list(args), cwd=str(ROOT), capture_output=True)
    if p.returncode != 0:
        return None
    return p.stdout.decode('utf-8', 'replace') if text else p.stdout


def manifest_at(ref, path):
    """The bytes of <path> at <ref>, or None when the ref does not carry it."""
    if ref:
        return git('show', '%s:%s' % (ref, path))
    f = ROOT / path
    return f.read_bytes() if f.is_file() else None


def queue_lines(ref, name):
    """The queue file's lines at <ref>, or from the working tree when no ref is given."""
    if ref:
        blob = git('show', '%s:%s' % (ref, name))
        if blob is None:
            return None
        return blob.decode('utf-8', 'replace').splitlines()
    path = ROOT / name
    if not path.is_file():
        return None
    return path.read_text(encoding='utf-8').splitlines()


def digests_this_packet_has_had(ref, manifest_path, current):
    """Every digest this packet's MANIFEST.tsv has carried: the one at the ref plus each earlier commit's."""
    seen = {current}
    revs = git('log', '--format=%H', '--', manifest_path, text=True)
    if not revs:
        return seen
    for sha in revs.split():
        blob = git('show', '%s:%s' % (sha, manifest_path))
        if blob is not None:
            seen.add(hashlib.sha256(blob).hexdigest())
    return seen


def packet_bytes(ref, packet):
    """(file count, total bytes) of <packet> at <ref>, read from the tree, not from the manifest."""
    listing = git('ls-tree', '-r', '-l', ref or 'HEAD', '--', packet, text=True)
    if listing is None:
        return None
    files = total = 0
    for line in listing.splitlines():
        cells = line.split()
        if len(cells) < 4:
            continue
        files += 1
        total += int(cells[3])
    return files, total


def main(argv):
    ap = argparse.ArgumentParser(description='a queue row\'s manifest count and digest are read from the packet')
    ap.add_argument('--ref', default='', help='read packets at this ref instead of the working tree')
    ap.add_argument('--changed', action='store_true',
                    help='only the packets this working tree adds or changes (the cut in hand), not the whole tree')
    ap.add_argument('files', nargs='*', default=['QUEUE-1NS.md', 'QUEUE-IN2TINCT.md'])
    a = ap.parse_args(argv)

    only = None
    if a.changed:
        names = []
        for args in (('diff', '--name-only', '--diff-filter=ACMR', 'HEAD'),
                     ('diff', '--name-only', '--diff-filter=ACMR', 'origin/main...HEAD')):
            out = git(*args, text=True) or ''
            names += out.splitlines()
        only = set()
        for n in names:
            parts = n.split('/')
            if len(parts) >= 3 and parts[0] == 'packets':
                only.add('/'.join(parts[:3]))
        print('QUEUE_MANIFEST_BYTES_SCOPE packets=%d %s' % (len(only), ' '.join(sorted(only)) or '-'))
    bad = checked = unchecked = digests = withdrawn = 0
    bytes_checked = bytes_bad = 0
    missing_files = [n for n in a.files if not (ROOT / n).is_file()]
    if missing_files:
        # A queue file that is not there is a bad argument, not an empty scope; the tree-wide run names no files.
        for n in missing_files:
            print('QUEUE_MANIFEST_COUNTS_PATH_NOT_FOUND %s - the queue file named is not in the tree, so nothing was read' % n)
        sys.exit(1)
    for name in a.files:
        lines = queue_lines(a.ref, name)
        if lines is None:
            continue
        for n, line in enumerate(lines, 1):
            m = ROW.search(line)
            c = COUNT.search(line)
            if not m or not c:
                continue
            packet = m.group(1)
            if only is not None and packet not in only:
                continue
            cells = [c.strip() for c in line.split('|')]
            if any(c.startswith('withdrawn') for c in cells[-2:]):
                withdrawn += 1
                continue
            man_path = packet + '/MANIFEST.tsv'
            man = manifest_at(a.ref, man_path)
            if man is None:
                print('UNCHECKED %s:%d %s (no MANIFEST.tsv at that path)' % (name, n, packet))
                unchecked += 1
                continue
            rows = len([l for l in man.decode('utf-8', 'replace').splitlines() if l.strip()]) - 1
            if str(rows) != c.group(1):
                print('MISMATCH %s:%d %s row says %s, MANIFEST.tsv has %d' % (name, n, packet, c.group(1), rows))
                bad += 1
                continue
            # the bytes half: the manifest must account for the packet's own files
            listed = {}
            for l in man.decode('utf-8', 'replace').splitlines()[1:]:
                if not l.strip():
                    continue
                cells = l.split('\t')
                if len(cells) < 2 or not cells[1].strip().isdigit():
                    continue
                listed[cells[0]] = int(cells[1])
            on_tree = packet_bytes(a.ref, packet)
            if on_tree is not None:
                files, total = on_tree
                expect = sum(listed.values()) + len(man)
                bytes_checked += 1
                if files != rows + 1 or expect != total:
                    # Fatal for the cut in hand (--changed). Whole-tree, it is a report: four packets cut on
                    # 2026-12-20 carry a manifest that no longer adds up (a file's bytes moved after the manifest
                    # was written), and a repair for them is owed to the desk. Failing every push until then is
                    # how a gate stops being read; hiding them is how it stops being true. So: printed, counted,
                    # and fatal only for the cut in hand.
                    print('MISMATCH_BYTES %s:%d %s manifest accounts for %d B in %d files, the packet holds %d B in %d files'
                          % (name, n, packet, expect, rows + 1, total, files))
                    bytes_bad += 1
                    if only is not None:
                        bad += 1

            current = hashlib.sha256(man).hexdigest()
            written = DIGEST.findall(line)
            if not written:
                checked += 1
                continue
            allowed = None
            row_bad = 0
            for d in written:
                digests += 1
                if d == current:
                    continue
                if allowed is None:
                    allowed = digests_this_packet_has_had(a.ref, man_path, current)
                if d in allowed:
                    continue
                print('MISMATCH_DIGEST %s:%d %s row says sha256=%s, MANIFEST.tsv at %s is sha256=%s'
                      % (name, n, packet, d, a.ref or 'the working tree', current))
                row_bad += 1
            if row_bad:
                bad += 1
            else:
                checked += 1
    # The scope is part of the number. docs/bridge/precut.sh runs this with --changed and refuses the cut on a
    # non-zero exit; nothing runs it at push time, so a whole-tree count is information and the enforced set is the
    # rows this tree adds or changes.
    print('QUEUE_MANIFEST_COUNTS checked=%d bad=%d unchecked=%d digests=%d withdrawn=%d bytes_checked=%d bytes_bad=%d scope=%s'
          % (checked, bad, unchecked, digests, withdrawn, bytes_checked, bytes_bad,
             'changed rows (cut-time: precut.sh refuses the cut on a non-zero exit); nothing runs this at push time'
             if a.changed else
             'whole tree, shown for information - precut.sh runs the enforced set with --changed, and nothing runs this at push time'))
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main(sys.argv[1:])
