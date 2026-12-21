#!/usr/bin/env python3
"""implement-editor-draft-read-is-not-an-absence: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'admin-code.js').read_text(encoding='utf-8').split('\n')
text = '\n'.join(T)
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-read-swallows-its-failure', line(531) == 'try { local = localStorage.getItem(editorLocalKey(path)); } catch { }', 'line 531: %r' % line(531))
check('the-precedence', line(541) == 'const v = local ?? draftContent ?? baseRef.current;', 'line 541: %r' % line(541))
check('the-load-writes-over-the-slot-it-read', line(543) == "try { localStorage.setItem(editorLocalKey(path), v); } catch { }", 'line 543: %r' % line(543))
check('the-publish-path-removes-a-matching-slot', 'local === fresh' in line(631) and 'removeItem(editorLocalKey(p))' in line(632), 'lines 631-632: %r %r' % (line(631), line(632)))
check('the-second-read-swallows-too', line(630) == 'try { local = localStorage.getItem(editorLocalKey(p)); } catch { }', 'line 630: %r' % line(630))
check('no-answer-distinguishes-the-cases', 'draftReadState' not in text, 'draftReadState occurrences: %d' % text.count('draftReadState'))
sys.exit(1 if fails else 0)
