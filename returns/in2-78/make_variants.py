#!/usr/bin/env python3
"""in2-78 (a): variants of an encoder-written mkv by in-place byte patch (same file size, all offsets stay valid; no re-encode, no remux).
  nocues      : the Cues element (1C53BB6B) is overwritten by one EBML Void element (EC) of the same total size. SeekHead still lists Cues (dangling).
  codecdelay0 : every CodecDelay (56AA) value set to 0 (same width). Moves the first packet pts from negative to 0 (the CodecDelay shift) while the Cue times stay as written.
  cuetime_plus: NOT a patch we can make for 'earlier than 0': CueTime is unsigned, so a Cue time below 0 cannot be written. Reported, not produced.
  cuetimes_neg: skipped for the same reason.
Usage: make_variants.py SRC.mkv OUTDIR"""
import sys, os
MASTER = {0x18538067, 0x1F43B675, 0xA0, 0x1654AE6B, 0xAE, 0x1549A966, 0x1C53BB6B, 0xBB, 0xB7}
def vint(b, i, keep):
    f = b[i]; n = 1
    while n <= 8 and not (f & (0x80 >> (n - 1))): n += 1
    v = f if keep else f & ((0x80 >> (n - 1)) - 1)
    for k in range(1, n): v = (v << 8) | b[i + k]
    return v, n, (not keep) and v == (1 << (7 * n)) - 1
def walk(b, i, end, out, want):
    while i < end:
        eid, n1, _ = vint(b, i, True); sz, n2, unk = vint(b, i + n1, False); s = i + n1 + n2; e = end if unk else s + sz
        if eid in want: out.append((eid, i, s, e))
        if eid in MASTER and eid != 0x1C53BB6B or (eid == 0x1C53BB6B and 0x1C53BB6B not in want): walk(b, s, e, out, want)
        i = e
src, od = sys.argv[1], sys.argv[2]; base = os.path.basename(src).replace("_orig.mkv", ""); b = bytearray(open(src, "rb").read())
# nocues
nb = bytearray(b); hits = []; walk(nb, 0, len(nb), hits, {0x1C53BB6B})
assert len(hits) == 1, hits
_, st, s, e = hits[0]; total = e - st
# Void: ID EC, size vint covering total-2-len(sizebytes)
nb[st] = 0xEC
if total - 2 < 127: nb[st + 1] = 0x80 | (total - 2); fill = st + 2
else:
    ln = total - 9; nb[st + 1] = 0x01; nb[st + 2:st + 9] = ln.to_bytes(7, "big"); fill = st + 9
nb[fill:e] = b"\x00" * (e - fill)
assert len(nb) == len(b)
open(f"{od}/{base}_nocues.mkv", "wb").write(nb)
# codecdelay0
cb = bytearray(b); hits = []; walk(cb, 0, len(cb), hits, {0x56AA})
for (_, st, s, e) in hits: cb[s:e] = b"\x00" * (e - s)
open(f"{od}/{base}_codecdelay0.mkv", "wb").write(cb)
open(f"{od}/{base}_orig.mkv", "wb").write(b) if os.path.abspath(src) != os.path.abspath(f"{od}/{base}_orig.mkv") else None
print(base, "cues bytes", total, "codecdelay elements patched", len(hits))
