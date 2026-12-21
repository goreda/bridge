#!/usr/bin/env python3
"""implement-node-source-refusal-witness: what the product names, and where the child starts."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'NodeSourcePreparation.swift').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-single-error-case', line(7) == 'public enum SourcePreparationError: Error, Equatable { case kind(String,String) }', 'line 7: %r' % line(7))
check('the-config-refusal-runs-before-any-child', 'kind("invalid_config"' in line(61), 'line 61: %r' % line(61))
check('the-request-file-refusal-runs-before-any-child', 'kind("request_file"' in line(74), 'line 74: %r' % line(74))
check('the-child-is-started-after-those-two', 'let raw=try run([' in line(75), 'line 75: %r' % line(75))
check('the-cancel-refusal-before-and-during', 'kind("cancelled"' in line(77) and 'kind("cancelled"' in line(93), 'lines 77/93: %r %r' % (line(77), line(93)))
check('the-result-and-cache-refusals', 'kind("bad_result"' in line(81) and 'kind("bad_cache"' in line(83), 'lines 81/83: %r %r' % (line(81), line(83)))
check('the-timeout-name', 'failure = "timeout"' in line(131), 'line 131: %r' % line(131))
check('the-release-removes-the-directory', 'removeItem(atPath:directory)' in line(20), 'line 20: %r' % line(20))
sys.exit(1 if fails else 0)
