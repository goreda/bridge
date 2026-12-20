#!/usr/bin/env python3
"""pp_split.import_first_tail accepts only an import-first reorder of the recorded prefix and returns the body untouched.
ACCEPT: exact reorder, import lift (subset of imports). REJECT: banner edit, extra import, duplicate import, import after banner, body not preserved."""
import importlib.util, pathlib, sys
R = pathlib.Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('pp_split', R / 'Tests/Structure/pp_split.py'); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
f = m.import_first_tail
PRE = '// ====\n//  X.swift - t\n// ====\nimport AppKit\nimport Foundation\n'
BODY = 'final class X {\n    var a = 1\n}\n'
cases = [
 ('reorder', 'import AppKit\nimport Foundation\n// ====\n//  X.swift - t\n// ====\n' + BODY, BODY),
 ('import-lift-subset', 'import AppKit\n// ====\n//  X.swift - t\n// ====\n' + BODY, BODY),
 ('banner-edit', 'import AppKit\nimport Foundation\n// ====\n//  X.swift - T\n// ====\n' + BODY, None),
 ('banner-deleted', 'import AppKit\nimport Foundation\n// ====\n' + BODY, None),
 ('extra-import', 'import AppKit\nimport Foundation\nimport IOKit\n// ====\n//  X.swift - t\n// ====\n' + BODY, None),
 ('duplicate-import', 'import AppKit\nimport AppKit\n// ====\n//  X.swift - t\n// ====\n' + BODY, None),
 ('wrong-import-order', 'import Foundation\nimport AppKit\n// ====\n//  X.swift - t\n// ====\n' + BODY, None),
 ('import-after-banner', '// ====\n//  X.swift - t\n// ====\nimport AppKit\nimport Foundation\n' + BODY, None),
 ('no-imports', '// ====\n//  X.swift - t\n// ====\n' + BODY, None),
]
bad = []
for n, t, want in cases:
    got = f(t, PRE)
    if got != want: bad.append((n, got, want))
# body mutants: the returned tail must differ from the original body (deletion/edit never hidden)
base = 'import AppKit\nimport Foundation\n// ====\n//  X.swift - t\n// ====\n'
for n, body in (('body-line-deleted', 'final class X {\n}\n'), ('body-line-edited', 'final class X {\n    var a = 2\n}\n'), ('body-line-added', BODY + '// x\n')):
    got = f(base + body, PRE)
    if got == BODY or got != body: bad.append((n, got, body))
if bad: print('FAIL', bad); sys.exit(1)
print('PASS import_first_tail: 2 accept, 7 reject, 3 body mutants visible')
