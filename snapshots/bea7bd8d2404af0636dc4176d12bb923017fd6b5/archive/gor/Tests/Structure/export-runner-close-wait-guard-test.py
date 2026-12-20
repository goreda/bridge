#!/usr/bin/env python3
"""Source guard (Swift NOT compiled): the runner waits a bounded 10 s for the pipeline's close on EVERY path (success included) before it reports backendHung, after the run and after verify
(15:26 Codemagic run: 73/73 frames delivered, backendHung at once because the wait only covered runs with a backend error). Mutants: the old error-only condition, a missing wait, a wait with no deadline."""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
src = open(os.path.join(ROOT, 'Sources/gor/Export/Job.swift')).read()
WAIT = 'if pipeline.closePending { let until = Date().addingTimeInterval(10); while pipeline.closePending, Date() < until { usleep(50_000) } }'
HUNG1 = 'if pipeline.closePending { lock.lock(); state = .done; lock.unlock(); holdScopeWhileClosePending(); return kept(.backendHung("backend close is still pending after the pipeline returned'
HUNG2 = 'if pipeline.closePending { lock.lock(); state = .done; lock.unlock(); holdScopeWhileClosePending(); return kept(.backendHung("backend close is still pending after verify'
def ok(t):
    i1, i2 = t.find(HUNG1), t.find(HUNG2)
    if i1 < 0 or i2 < 0: return False
    return t[:i1].rstrip().endswith(WAIT) and t[:i2].rstrip().endswith(WAIT) and t.count(WAIT) == 2
if not ok(src): print('FAIL: waits missing or not directly before both backendHung returns'); sys.exit(1)
muts = {'error-only': src.replace(WAIT, 'if pipeline.closePending, backendError != nil { let until = Date().addingTimeInterval(4); while pipeline.closePending, Date() < until { usleep(50_000) } }', 1),
        'no wait after run': src.replace(WAIT, '', 1), 'no deadline': src.replace('Date() < until', 'true', 1), 'wait after verify removed': src[::-1].replace(WAIT[::-1], '', 1)[::-1]}
bad = [k for k, v in muts.items() if ok(v)]
if bad: print('FAIL: mutants not caught', bad); sys.exit(1)
print('PASS: bounded 10 s close wait on the run path and the verify path, 4 mutants caught (Swift not compiled; behaviour NOT_RUN)')
