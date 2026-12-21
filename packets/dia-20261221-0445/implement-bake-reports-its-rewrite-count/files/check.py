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
check('bake-returns-a-string', line(717) == 'public static func bake(_ content: String) -> String {', 'line 717: %r' % line(717))
check('the-pattern-names-the-define', 'PHOTON_SHARP_AMOUNT_CEIL' in line(718), 'line 718: %r' % line(718))
check('a-failed-pattern-returns-the-input', line(720) == 'guard let re = try? NSRegularExpression(pattern: pattern) else { return content }', 'line 720: %r' % line(720))
check('the-bake-replaces-and-returns', 'stringByReplacingMatches' in line(722), 'line 722: %r' % line(722))
check('no-rewrite-count-is-read', 'numberOfMatches' not in ' '.join(line(n) for n in range(717, 724)), 'lines 717-723')
check('both-routes-bake-the-shared-base', line(729) == 'let main = bake(shaderTemplate)', 'line 729: %r' % line(729))
check('the-compute-marker-refusal', line(732) == 'if main.contains("//!COMPUTE") { return "#error unexpected //!COMPUTE in main template" }', 'line 732: %r' % line(732))
check('temporal-appends-phase2', line(735) == 'case .temporal: return main + phase2', 'line 735: %r' % line(735))
sys.exit(1 if fails else 0)
