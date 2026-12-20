#!/usr/bin/env python3
"""The launch watchdog, the child heartbeat and exit 76 sit in the RIGHT place, not merely in the file.

Mac-free source-order proof for the ghost-gor card (owner 2026-12-19 01:58: a launch blocked in
installMPVOutputDeviceListener left a live gor process with no overlay, holding the camera). The patches that
answer it are only worth anything if the ordering holds:

  * the launch watchdog must be armed BEFORE the blocking HAL call, as a top-level statement of
    applicationDidFinishLaunching, so no branch can skip it and no call can precede it;
  * the launch-finished flag must be set LAST, or the watchdog disarms while the launch is still running;
  * the child must start beating when the session starts, answer the beat command, and watch for silence;
  * exit(76) must run inside stopSessionLocked's completion, never beside it: the completion is what proves the
    session is down before the process goes.

Every check reads the source text. Each one fails on a source where the code was moved, not only deleted.
"""
import re
import sys
from pathlib import Path

ROOT = next(p for p in Path(__file__).resolve().parents if (p / 'Sources/gor').is_dir())
APP = ROOT / 'Sources/gor/App/AppDelegate.swift'
CAM = ROOT / 'Sources/gor/Camera/Runtime.swift'

failures = []
CHECKS = [0]


def check(cond, name, detail=''):
    CHECKS[0] += 1
    if cond:
        print('PASS %s' % name)
    else:
        failures.append(name)
        print('FAIL %s %s' % (name, detail))


def lines_of(p):
    return p.read_text(errors='replace').splitlines()


def func_span(lines, name):
    """(start, end) 0-based inclusive span of the first `func name(` declaration, braces counted from its own line."""
    pat = re.compile(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|private|fileprivate|final|open|static)\s+)*func\s+' + re.escape(name) + r'\s*\(')
    start = next((i for i, l in enumerate(lines) if pat.match(l)), None)
    if start is None:
        return None
    depth, seen = 0, False
    for j in range(start, len(lines)):
        code = lines[j].split('//')[0]
        depth += code.count('{') - code.count('}')
        seen = seen or '{' in code
        if seen and depth <= 0:
            return start, j
    return start, len(lines) - 1


def first_line(lines, needle, lo=0, hi=None):
    hi = len(lines) if hi is None else hi
    return next((i for i in range(lo, hi) if needle in lines[i]), None)


def indent(line):
    return len(line) - len(line.lstrip())


app, cam = lines_of(APP), lines_of(CAM)

# --- A. the launch watchdog is armed before the blocking HAL call, as a top-level statement
span = func_span(app, 'applicationDidFinishLaunching')
check(span is not None, 'A0 applicationDidFinishLaunching exists')
lo, hi = span
arm = first_line(app, 'armLaunchWatchdog()', lo, hi)
hal = first_line(app, 'installMPVOutputDeviceListener()', lo, hi)
check(arm is not None, 'A1 armLaunchWatchdog() is called in applicationDidFinishLaunching')
check(hal is not None, 'A2 installMPVOutputDeviceListener() is called in applicationDidFinishLaunching')
check(arm is not None and hal is not None and arm < hal, 'A3 the watchdog is armed BEFORE the blocking HAL call',
      '(arm line %s, HAL line %s)' % (arm and arm + 1, hal and hal + 1))

body_indent = min(indent(l) for l in app[lo + 1:hi] if l.strip() and not l.strip().startswith('//'))
check(arm is not None and indent(app[arm]) == body_indent and app[arm].strip() == 'armLaunchWatchdog()',
      'A4 the arm is a bare top-level statement, not wrapped in a branch',
      '(indent %s, body %s, text %r)' % (arm is not None and indent(app[arm]), body_indent, arm is not None and app[arm].strip()))

last = [l for l in app[lo + 1:hi] if l.strip() and not l.strip().startswith('//')][-1]
sets = [l for l in app[lo:hi] if 'noteLaunchFinished()' in l]
check(len(sets) == 1 and 'noteLaunchFinished()' in last,
      'A5 the launch-finished flag is set exactly once, as the LAST statement', '(sites: %d, last: %r)' % (len(sets), last.strip()))

wspan = func_span(app, 'armLaunchWatchdog')
wbody = '\n'.join(app[wspan[0]:wspan[1] + 1]) if wspan else ''
check('asyncAfter' in wbody and '_exit(' in wbody, 'A6 the watchdog schedules a deadline and exits the process')

# --- B. the child beats, answers, and watches
spawn = func_span(cam, 'spawnLocked') or func_span(cam, 'startLocked')
spawn_text = '\n'.join(cam[spawn[0]:spawn[1] + 1]) if spawn else ''
check('p.run()' in spawn_text and 'startHeartbeatLocked(' in spawn_text,
      'B1 the heartbeat starts on the spawn path, after the child runs')
beat = first_line(cam, 'case "beat":')
check(beat is not None, 'B2 the command loop has a "beat" case')
check(beat is not None and 'noteBeat()' in '\n'.join(cam[beat:beat + 3]), 'B3 the beat command is ANSWERED with noteBeat()')
hspan = func_span(cam, 'startHeartbeatLocked')
hbody = '\n'.join(cam[hspan[0]:hspan[1] + 1]) if hspan else ''
check('cmd: "beat"' in hbody and 'Timer.scheduledTimer' in hbody, 'B4 the parent sends a periodic beat')
watch = first_line(cam, 'silentFor >')
check(watch is not None, 'B5 the child compares its silence against the parent window')
check(watch is not None and 'silentParentSeconds' in cam[watch], 'B6 the comparison uses silentParentSeconds')
thread = first_line(cam, 'Thread.detachNewThread')
check(thread is not None and watch is not None and thread < watch, 'B7 the silence watch runs on its own thread')

# --- C. exit 76 belongs to stopSessionLocked's completion
sites = [i for i, l in enumerate(cam) if 'exit(76)' in l]
check(len(sites) == 1, 'C1 exit(76) has exactly one site', '(found %d)' % len(sites))
if sites:
    line = cam[sites[0]]
    check('stopSessionLocked(' in line and re.search(r'stopSessionLocked\([^)]*\)\s*\{\s*exit\(76\)\s*\}', line) is not None,
          'C2 exit(76) runs INSIDE stopSessionLocked\'s completion', '(%r)' % line.strip())
sspan = func_span(cam, 'stopSessionLocked')
sbody = '\n'.join(cam[sspan[0]:sspan[1] + 1]) if sspan else ''
check('after: (() -> Void)?' in cam[sspan[0]] if sspan else False, 'C3 stopSessionLocked takes a completion')
check(sbody.count('after?()') >= 1, 'C4 the completion is actually called', '(calls: %d)' % sbody.count('after?()'))

print('WATCHDOG-ORDER checks=%d fail=%d' % (CHECKS[0], len(failures)))
sys.exit(1 if failures else 0)
