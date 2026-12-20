#!/usr/bin/env python3
"""shader-bake-returns-its-input: the refusal returns the caller's string."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
T = (root / 'PhotonSharpShaderGenerator.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n-1].strip()
body = [line(n) for n in range(717, 724)]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('bake-is-public-and-nonthrowing', line(717) == 'public static func bake(_ content: String) -> String {', 'line 717: %r' % line(717))
check('pattern-is-a-literal', 'let pattern = #"' in line(718), 'line 718: %r' % line(718))
check('refusal-returns-the-input', line(720) == 'guard let re = try? NSRegularExpression(pattern: pattern) else { return content }', 'line 720: %r' % line(720))
check('refusal-carries-no-record', not any(w in ' '.join(body) for w in ('lastBake', 'failed', 'error', 'count')), 'lines 717-723')
check('emit-uses-bake-for-both-routes', line(729).startswith('let main = bake(') and line(734).startswith('case .main: return main'), 'lines 729/734: %r / %r' % (line(729), line(734)))
check('file-has-one-fatal-guard-for-another-condition', sum(1 for l in T if '#error' in l) == 1, 'lines carrying #error')
sys.exit(1 if fails else 0)
