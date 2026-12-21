#!/usr/bin/env python3
"""implement-emitglsl-typed-refusal: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
G = (root / 'PhotonSharpShaderGenerator.swift').read_text(encoding='utf-8').split('\n')
def g(n): return G[n - first].strip()
cf = int((root / 'first_line-caller.txt').read_text().strip())
C = (root / 'photon-sharp-tests-main.swift').read_text(encoding='utf-8').split('\n')
def c(n): return C[n - cf].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('emitglsl-returns-a-string', g(728) == 'public static func emitGLSL(route: SharpRoute = .main) -> String {', 'line 728: %r' % g(728))
check('the-compute-refusal-is-shader-text', g(732) == 'if main.contains("//!COMPUTE") { return "#error unexpected //!COMPUTE in main template" }', 'line 732: %r' % g(732))
check('main-returns-the-bake', g(734) == 'case .main: return main', 'line 734: %r' % g(734))
check('temporal-appends-phase2', g(735) == 'case .temporal: return main + phase2', 'line 735: %r' % g(735))
check('no-typed-refusal-in-the-emit-path', 'refus' not in ' '.join(g(n) for n in range(725, 738)), 'lines 725-737')
check('the-caller-reads-a-string-main', 'emitGLSL(route: .main)' in c(29), 'caller line 29: %r' % c(29))
check('the-caller-reads-a-string-temporal', 'emitGLSL(route: .temporal)' in c(30), 'caller line 30: %r' % c(30))
sys.exit(1 if fails else 0)
