#!/usr/bin/env python3
"""Source-shape guard: StreamInventoryProbe.sha256Hex uses CryptoKit on Darwin (the encoder capability read hashes the running executable and must
finish inside the 4 s refresh bound) and keeps SHA256Core as the non-CryptoKit fallback; digest format stays lowercase hex; deadline and cancel
stay checked between 1 MiB steps. NOT a behaviour test (the Swift KAT and timing test are NOT_RUN without a Mac). Mutants must go RED."""
import pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
SRC = (R / 'Sources/gor/Picture/StreamInventory.swift').read_text()
def body(s):
    i = s.index('static func sha256Hex(fd: Int32'); o = s.index('{', i); d = 0
    for j in range(o, len(s)):
        d += (s[j] == '{') - (s[j] == '}')
        if d == 0: return s[o:j + 1]
    raise AssertionError('unbalanced')
NEED = ['var h = CryptoKit.SHA256()', 'var h = SHA256Core()', 'h.update(bufferPointer: UnsafeRawBufferPointer(rebasing: $0[0..<n]))', 'h.update(buf[0..<n])',
        'h.finalize().map { String(format: "%02x", $0) }.joined()', 'return h.finishHex()', 'if cancel.isCancelled { throw InventoryRefusal.cancelled }',
        'if budget.expired { throw InventoryRefusal.deadlineExceeded }', 'count: 1 << 20']
def check(s):
    e = [n for n in NEED if n not in body(s)]
    if 'import CryptoKit' not in s: e.append('import')
    return e
errs = check(SRC)
muts = {'no cryptokit': ('var h = CryptoKit.SHA256()', 'var h = SHA256Core()'), 'uppercase': ('"%02x"', '"%02X"'), 'no deadline': ('if budget.expired { throw InventoryRefusal.deadlineExceeded }', ''),
        'no cancel': ('if cancel.isCancelled { throw InventoryRefusal.cancelled }', ''), 'no fallback': ('h.update(buf[0..<n])', 'fatalError()')}
for n, (a, b) in muts.items():
    bd = body(SRC); assert a in bd, 'anchor in body ' + n
    if not check(SRC.replace(bd, bd.replace(a, b, 1), 1)): errs.append('mutant not caught: ' + n)
if errs: print('FAIL', errs); sys.exit(1)
print('ok: sha256Hex pinned, %d mutants caught' % len(muts))
