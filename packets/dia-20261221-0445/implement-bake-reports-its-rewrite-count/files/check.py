#!/usr/bin/env python3
"""implement-bake-reports-its-rewrite-count: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'PhotonSharpShaderGenerator.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-refusal-type', line(708) == 'public enum ShaderRefusal: Error, Equatable, Sendable {', 'line 708: %r' % line(708))
check('the-rewrite-unavailable-case', line(709) == 'case rewriteUnavailable', 'line 709: %r' % line(709))
check('the-compute-marker-case', line(710) == 'case unexpectedComputeMarker(String)', 'line 710: %r' % line(710))
check('bake-answers-a-result', line(724) == 'public static func bake(_ content: String) -> Result<String, ShaderRefusal> {', 'line 724: %r' % line(724))
check('the-internal-seam', line(729) == 'static func bake(_ content: String, pattern: String) -> Result<String, ShaderRefusal> {', 'line 729: %r' % line(729))
check('a-pattern-that-cannot-be-built-is-a-refusal', line(731) == 'guard let re = try? NSRegularExpression(pattern: pattern) else { return .failure(.rewriteUnavailable) }', 'line 731: %r' % line(731))
check('emitglsl-answers-a-result', line(739) == 'public static func emitGLSL(route: SharpRoute = .main) -> Result<String, ShaderRefusal> {', 'line 739: %r' % line(739))
check('the-compute-refusal-carries-its-text', line(747) == 'return .failure(.unexpectedComputeMarker("#error unexpected //!COMPUTE in main template"))', 'line 747: %r' % line(747))
check('the-two-success-paths', line(750) == 'case .main: return .success(main)' and line(751) == 'case .temporal: return .success(main + phase2)', 'lines 750/751')
check('no-rewrite-count-in-the-bake', 'numberOfMatches' not in '\n'.join(T) and 'rewriteCountNotOne' not in '\n'.join(T), 'lines 713-755')
sys.exit(1 if fails else 0)
