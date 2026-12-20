#!/usr/bin/env python3
"""drop-discards-a-rejected-font: a refused dropped font leaves no record."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'app.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
handler = [line(n) for n in range(1407, 1427)]
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('loop-over-every-dropped-file', line(1415) == 'for (const f of files) {', 'line 1415: %r' % line(1415))
check('add-is-awaited-and-assigned', line(1417).startswith('last = await addFontFile('), 'line 1417: %r' % line(1417))
check('catch-is-empty', line(1418) == '} catch {' and line(1419) == '}', 'lines 1418-1419: %r / %r' % (line(1418), line(1419)))
check('no-note-in-the-drop-handler', not any('showNote(' in l for l in handler), 'lines 1407-1426')
check('no-count-of-refused-files', not any('++' in l for l in handler), 'lines 1407-1426')
check('last-selects-the-text-face', line(1422) == 'if (last) {' and 'setBodyFace(last.slug)' in line(1424), 'lines 1422/1424')
sys.exit(1 if fails else 0)
