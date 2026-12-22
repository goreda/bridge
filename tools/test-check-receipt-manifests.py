#!/usr/bin/env python3
"""Two-way test for the receipt-manifest gate: a manifest claim passes, a file digest is not one.

The damage this covers is 2026-12-21: the gate read every 64-hex value after `sha256` as a claim about the
packet MANIFEST, so a row that also recorded the sha256 of a file it hadhed was refused as if it had named the
wrong manifest. The desk then wrote the file digest as sixteen hex and an ellipsis - evidence weakened, gate
not fixed. This test reads a real packet's real MANIFEST digest out of the tree and requires the gate to tell a
manifest claim, a file digest, and a wrong digest apart, so neither direction rests on the day it was written.

checks: the classifier reads the label before each digest; a manifest claim on a real packet passes; a row with
only a file digest is refused and says so; a row with both passes; a row with no digest is refused; a manifest
claim on the wrong digest is refused and names the packet.
"""
import importlib.util
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('receipts', HERE / 'check-receipt-manifests.py')
G = importlib.util.module_from_spec(spec)
spec.loader.exec_module(G)
fails = 0


def check(name, ok, out=""):
    global fails
    print(("OK %s" % name) if ok else ("FAIL %s: %s" % (name, out)))
    if not ok:
        fails += 1


PACKET = 'packets/dia-20261221-2232/implement-srt-missing-end-is-not-a-bad-timestamp'
real = G.digest_of(PACKET + '/MANIFEST.tsv')
if not real:
    print('FAIL the test needs a real packet with a MANIFEST.tsv: %s' % PACKET)
    sys.exit(1)
wrong = 'f' * 64
filedig = 'a' * 64


def row(extra):
    return ('| `implement-srt-missing-end-is-not-a-bad-timestamp` | 1ns | 2026-12-21 | "2695" | `a` | `b` | '
            'desk.md | %s |' % extra)


# 1. the classifier reads the label, not the position
roles = dict(G.digest_roles('`PACKET_MANIFEST_OK rows=14 sha256=%s` file sha256=%s dosya sha256=%s sha256=%s'
                            % (real, filedig, filedig, wrong)))
check("a PACKET_MANIFEST label is a manifest claim", roles.get(real) == 'manifest', str(roles))
check("a file label is a file digest", G.digest_roles('file sha256=%s' % filedig)[0][1] == 'file')
check("a Turkish dosya label is a file digest", G.digest_roles('dosya sha256=%s' % filedig)[0][1] == 'file')
check("a bare sha256= stays a claim", G.digest_roles('sha256=%s' % wrong)[0][1] == 'unlabelled')

# 2. a manifest claim on the packet's real digest passes
problems, resolved = G.check_line('RETURNS-1NS.md', row('MANIFEST sha256=%s' % real))
check("a manifest claim on the real digest passes", not problems and resolved, str(problems))

# 3. a row that names only a file digest is refused, and for the right reason
problems, _ = G.check_line('RETURNS-1NS.md', row('file sha256=%s' % filedig))
check("a row with only a file digest is refused", bool(problems), str(problems))
check("the refusal says no MANIFEST was named", any('no sha256 of the packet MANIFEST' in p for p in problems),
      str(problems))
check("the refusal calls the digest a file digest", any('file digest' in p for p in problems), str(problems))

# 4. a row that names both passes on the manifest claim
problems, _ = G.check_line('RETURNS-1NS.md', row('file sha256=%s; MANIFEST sha256=%s' % (filedig, real)))
check("a row with a file digest and the manifest digest passes", not problems, str(problems))

# 5. a row with no digest at all is refused
problems, _ = G.check_line('RETURNS-1NS.md', row('the image it measured, honestly'))
check("a row with no digest is refused", any('no sha256' in p for p in problems), str(problems))

# 6. a manifest claim on the wrong digest is refused and names the packet
problems, _ = G.check_line('RETURNS-1NS.md', row('MANIFEST sha256=%s' % wrong))
check("a manifest claim on a wrong digest is refused", any('name no MANIFEST.tsv' in p for p in problems),
      str(problems))

# 7. the appended-columns grandfather: a row whose claim cells are unchanged and which only gained
#    trailing cells is the same claim, and it can still fail (2026-12-22, five columns added to DISPATCH)
origin_row = '\t'.join(['a-card', 'in2', '2026-12-22T10:00:00+03:00', 'abc123', '', 'placed 10:00', '-'])
appended = origin_row + '\t' + '\t'.join(['implement', '', '', '', ''])
claim_changed = '\t'.join(['a-card', 'in2', '2026-12-22T10:00:00+03:00', 'abc123', '', 'placed 11:00', '-']) + \
    '\t' + '\t'.join(['implement', '', '', '', ''])
G._ORIGIN = {('a-card', 'abc123'): origin_row}
base = {G.line_key('docs/DISPATCH.tsv', origin_row)}
check("appended cells only is the same claim", G.same_claim_with_appended_columns('docs/DISPATCH.tsv', appended, base))
check("a changed claim cell is not the same claim",
      not G.same_claim_with_appended_columns('docs/DISPATCH.tsv', claim_changed, base))
check("a claim whose origin row is not in the baseline is refused",
      not G.same_claim_with_appended_columns('docs/DISPATCH.tsv', appended, set()))
check("another surface gets no grandfather", not G.same_claim_with_appended_columns('RETURNS-1NS.md', appended, base))
G._ORIGIN = None

G._CLOSED[0] = 0
head = __import__('subprocess').run(['git', 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip()
closed = ('returned 2026-12-23: no measured-image manifest digest exists in this repository: the packet commit '
          '0123456789abcdef0123456789abcdef01234567 is not in this tree (`git cat-file -e` exits 128), so the image '
          'cannot be named and the original evidence is not here.')
check("a closed row whose commit is not here passes", G.unrepairable_close(closed) == [])
resolved = closed.replace('0123456789abcdef0123456789abcdef01234567', head)
ok = G.unrepairable_close(resolved)
check("a closed row whose commit IS here is refused", bool(ok), ok)
check("a row with no close marker is not read as one", G.unrepairable_close('returned - nothing here') is None)
row = '\t'.join(['a-card', '1ns', '2026-12-23T00:00:00+0300', '0123456789abcdef0123456789abcdef01234567', '', closed, '-'])
problems, _ = G.check_line('docs/DISPATCH.tsv', row)
check("the closed row is counted, not failed", problems == [] and G._CLOSED[0] == 1, (problems, G._CLOSED[0]))

print("RECEIPT_MANIFEST_TEST %s fails=%d" % ("OK" if fails == 0 else "RED", fails))
sys.exit(1 if fails else 0)
