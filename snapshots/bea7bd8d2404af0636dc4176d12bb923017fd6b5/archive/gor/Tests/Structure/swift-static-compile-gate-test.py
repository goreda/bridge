#!/usr/bin/env python3
"""Linux static gate for compile errors that the Linux harnesses cannot see (AppKit/XCTest files are not built here).
Catches the three classes that broke the owner's 01:02 macOS build: (1) @discardableResult not directly on a func/init,
(2) members called through `persistentConnection` that the PlayerPersistentEventChannel protocol chain lacks,
(3) CropFitEvidenceEncoder.Stage cases used (emitCropFit(.x / Stage .x) but not declared.
Source-level only; this is NOT a compiler. macOS swift build stays the real gate (NOT_RUN on Linux)."""
import pathlib, re, sys
R = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '.')
S = R / 'Sources/gor'
fail = []
files = {p: p.read_text(errors='replace') for p in S.rglob('*.swift')}
# (1) attribute placement
for p, t in files.items():
    L = t.split('\n')
    for i, l in enumerate(L):
        if l.strip() == '@discardableResult':
            j = i + 1
            while j < len(L) and (not L[j].strip() or L[j].strip().startswith('//') or L[j].strip().startswith('@')):
                j += 1
            nxt = L[j] if j < len(L) else ''
            if not re.search(r'\b(func|init)\b', nxt):
                fail.append('%s:%d @discardableResult not on a func: %s' % (p.relative_to(R), i + 1, nxt.strip()[:70]))
# (2) protocol members
mpv = (S / 'Engine/MPVCommand.swift').read_text()
def proto_members(name, seen=None):
    m = re.search(r'protocol %s\s*(?::\s*([^{]+))?\{(.*?)\n\}' % name, mpv, re.S)
    if not m: return set()
    mem = set(re.findall(r'(?:func|var)\s+(\w+)', m.group(2)))
    for parent in (m.group(1) or '').split(','):
        parent = parent.strip()
        if parent and parent != 'AnyObject': mem |= proto_members(parent)
    return mem
mem = proto_members('PlayerPersistentEventChannel')
pc = files.get(S / 'Player/PPController.swift', '')
if 'let persistentConnection: any PlayerPersistentEventChannel' in pc:
    for p, t in files.items():
        for m in re.finditer(r'\bpersistentConnection\.(\w+)', t):
            if m.group(1) not in mem:
                fail.append('%s: persistentConnection.%s is not a PlayerPersistentEventChannel member' % (p.relative_to(R), m.group(1)))
# (3) Stage cases
enc = (S / 'Core/Diag.swift').read_text().split('// MARK: - CropFitEvidenceEncoder.swift', 1)[1]
sm = re.search(r'enum Stage: String \{(.*?)\n    \}', enc, re.S)
cases = set(re.findall(r'\b(\w+)\b', ' '.join(l.split('case', 1)[1] for l in sm.group(1).split('\n') if 'case' in l))) if sm else set()
for p, t in files.items():
    for m in re.finditer(r'emitCropFit(?:Landing)?\(\s*\.(\w+)', t):
        if m.group(1) not in cases:
            fail.append('%s: emitCropFit(.%s) not a CropFitEvidenceEncoder.Stage case' % (p.relative_to(R), m.group(1)))
if fail:
    print('FAIL'); [print(' -', f) for f in fail]; sys.exit(1)
print('PASS swift-static-compile-gate-test (%d files; protocol members %d; stage cases %d)' % (len(files), len(mem), len(cases)))
