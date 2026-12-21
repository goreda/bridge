#!/usr/bin/env python3
"""implement-reload-guard-without-storage: the gap the implementation must close."""
import pathlib, sys
root = pathlib.Path(sys.argv[1])
first = int((root / 'first_line.txt').read_text().strip())
T = (root / 'release-watch.js').read_text(encoding='utf-8').split('\n')
def line(n): return T[n - first].strip()
fails = 0
def check(name, ok, detail=''):
    global fails
    if not ok: fails += 1
    print('CHECK %s %s %s' % (name, 'PASS' if ok else 'FAIL', detail))
check('the-guard-key', line(12) == "const GUARD = 'middots-release-reload';", 'line 12: %r' % line(12))
check('the-gap-between-checks', line(24) == 'if (now - lastCheck < MIN_GAP_MS) return;', 'line 24: %r' % line(24))
check('never-reload-while-editing', line(32) == 'if (editing()) { lastCheck = 0; return; } // never pull the page out from under typing', 'line 32: %r' % line(32))
check('the-guard-read-is-swallowed', line(34) == 'try { tried = sessionStorage.getItem(GUARD); } catch { }', 'line 34: %r' % line(34))
check('the-guard-is-trusted-when-it-matches', line(35) == 'if (tried === live) return; // already reloaded for this token: no loop', 'line 35: %r' % line(35))
check('the-guard-write-is-swallowed', line(36) == 'try { sessionStorage.setItem(GUARD, live); } catch { }', 'line 36: %r' % line(36))
check('the-reload-comes-after-the-guard', line(37) == 'location.reload();', 'line 37: %r' % line(37))
check('the-outer-catch-is-empty', line(38) == '} catch { } finally { busy = false; }', 'line 38: %r' % line(38))
sys.exit(1 if fails else 0)
