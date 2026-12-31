#!/usr/bin/env python3
"""test-prepush-verdict-refusal.py - does the refusal fire, and does it fire for the right reason?

2026-12-31 (main): the pre-push step refuses a gate whose run leaves no verdict line. The function under test is
`run_gate()` in tools/bridge-prepush.sh; it is extracted from that file rather than copied, so this test measures the
refusal that actually ships and cannot drift from it.

Arms, each one a state a gate was seen in that night:
  1. a gate that prints nothing                 -> refused, class=none
  2. a gate that prints `_OK` and exits 0       -> passes, no refusal
  3. a gate that prints `_RED` and exits 1      -> its red passes through, no refusal (a refusal here would hide the
                                                   gate's own reason)
  4. a gate that prints `_RED` and exits 0      -> refused, the word and the exit disagree
  5. a gate that prints `_NOTHING_TO_MEASURE`   -> passes, and is counted as not-measured, NOT as a pass

Usage: tools/test-prepush-verdict-refusal.py
Exit: 0 all arms held, 1 an arm failed.
"""
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
PREPUSH = os.path.join(HERE, 'bridge-prepush.sh')


def run_gate_source():
    text = open(PREPUSH, encoding='utf-8').read()
    i = text.index('run_gate() {')
    j = text.index('\n}\n', i) + 3
    return text[i:j]


def harness(body):
    """A script with the shipped run_gate() and the counters it touches, and one arm in it."""
    src = ("#!/bin/sh\ngates=0\nnot_measured=0\nnothing=0\nnotapp_names=''\nnotapp_reasons=''\n"
           + run_gate_source()
           + "\n" + body + "\necho \"HARNESS rc=$? gates=$gates not_measured=$not_measured\"\n")
    f = tempfile.NamedTemporaryFile('w', suffix='.sh', delete=False, encoding='utf-8')
    f.write(src)
    f.close()
    os.chmod(f.name, 0o755)
    return f.name


fails = 0


def arm(name, body, want_rc, want_in, want_not_in=""):
    global fails
    r = subprocess.run(['sh', harness(body)], capture_output=True, text=True, cwd=ROOT)
    out = r.stdout + r.stderr
    ok = (r.returncode == want_rc and want_in in out and (not want_not_in or want_not_in not in out))
    print(('OK   %s' % name) if ok else ('FAIL %s: rc=%d out=%r' % (name, r.returncode, out[-300:])))
    if not ok:
        fails += 1


arm('a gate that prints nothing is refused', 'run_gate true', 1, 'no verdict token class=none')
arm('a gate that prints _OK and exits 0 passes', "run_gate printf 'X_OK measured=1\\n'", 0,
    'HARNESS rc=0 gates=1 not_measured=0')
# the harness's own exit is 0 here because its last command is the echo; the number that matters is `HARNESS rc=`,
# which is run_gate's return: a red gate's code passes through unchanged.
arm('a red gate keeps its own refusal', "run_gate sh -c 'printf \"X_RED findings=1\\\\n\"; exit 1'", 0,
    'HARNESS rc=1 gates=1 not_measured=0', 'PREPUSH_REFUSED')
arm('a gate whose word and exit disagree is refused', "run_gate printf 'X_RED findings=1\\n'", 1,
    'verdict and exit disagree class=red exit=0')
arm('a not-measured run is counted apart from the passes', "run_gate printf 'X_NOTHING_TO_MEASURE scope=none\\n'", 0,
    'HARNESS rc=0 gates=1 not_measured=1')
# 2026-12-31 (main): a gate that says it could not run has not measured and has not refused. It continues on rc=2 and
# is counted, named, apart from the passes - the same mechanism as the NOTHING family, not a new one. An rc it was
# not given (anything but 0 and 2) is still a stop, so NOT_RUN cannot become an opt-out by exiting with an error.
arm('a NOT_RUN gate that exits 2 continues, counted not-measured',
    "run_gate sh -c 'printf \"X_NOT_RUN no product tree given\\n\"; exit 2'", 0,
    'HARNESS rc=0 gates=1 not_measured=1', 'PREPUSH_REFUSED')
arm('a NOT_RUN gate that exits 1 still stops the push',
    "run_gate sh -c 'printf \"X_NOT_RUN input vanished\\n\"; exit 1'", 0,
    'HARNESS rc=1 gates=1 not_measured=1', 'PREPUSH_REFUSED')
arm('a NOT_RUN token is classed not-measured, not as no-verdict',
    "run_gate sh -c 'printf \"X_NOT_RUN input vanished\\n\"; exit 2'", 0,
    'not_measured=1', 'no verdict token')

# 2026-12-31 (main): the twice rule fired for thirteen gates because it compared NAMES. Its comparison is extracted
# from the shipped script and run here, so a fire count of zero is never the proof - the two states it must tell apart
# are measured. A gate handed an empty population twice does NOT fire; a non-empty own scope with the same reason DOES.
def compare_source():
    text = open(PREPUSH, encoding='utf-8').read()
    i = text.index('nm_compare() {')
    j = text.index('\n}\n', i) + 3
    return text[i:j]


def arm_twice(name, prev, now, want):
    global fails
    src = ("#!/bin/sh\n" + compare_source()
           + "\nprintf 'OUT=%s\\n' \"$(nm_compare '" + prev + "' '" + now + "')\"\n")
    f = tempfile.NamedTemporaryFile('w', suffix='.sh', delete=False, encoding='utf-8')
    f.write(src)
    f.close()
    os.chmod(f.name, 0o755)
    r = subprocess.run(['sh', f.name], capture_output=True, text=True)
    out = (r.stdout + r.stderr).strip()
    ok = ('OUT=%s' % want) in out
    print(('OK   %s' % name) if ok else ('FAIL %s: want OUT=%r got %r' % (name, want, out[-200:])))
    if not ok:
        fails += 1


arm_twice('an empty own scope twice does not fire',
          'g.py:reason=NOTHING_TO_MEASURE:empty', 'g.py:reason=NOTHING_TO_MEASURE:empty', '')
arm_twice('a non-empty own scope with the same reason fires',
          'g.py:reason=NOTHING_TO_MEASURE:nonempty', 'g.py:reason=NOTHING_TO_MEASURE:nonempty',
          'g.py:reason=NOTHING_TO_MEASURE:nonempty')
arm_twice('the same gate with a different reason does not fire',
          'g.py:reason=NOTHING_TO_MEASURE:nonempty', 'g.py:reason=NOT_RUN:nonempty', '')
arm_twice('a gate that was measured last time does not fire',
          'other.py:reason=NOTHING_TO_MEASURE:nonempty', 'g.py:reason=NOTHING_TO_MEASURE:nonempty', '')

# The scope vocabulary itself, extracted and run (main, 2026-12-31): a field the detector cannot see is a field that
# makes a fixed gate look unfixed, so the list is measured with the gate's own function rather than trusted.
def scope_source():
    text = open(PREPUSH, encoding='utf-8').read()
    i = text.index('nm_own_scope() {')
    j = text.index('\n}\n', i) + 3
    return text[i:j]


def arm_scope(name, line, want):
    global fails
    src = "#!/bin/sh\n" + scope_source() + "\nprintf 'OUT=%s\\n' \"$(nm_own_scope '" + line.replace("'", "") + "')\"\n"
    f = tempfile.NamedTemporaryFile('w', suffix='.sh', delete=False, encoding='utf-8')
    f.write(src)
    f.close()
    os.chmod(f.name, 0o755)
    r = subprocess.run(['sh', f.name], capture_output=True, text=True)
    out = (r.stdout + r.stderr).strip()
    ok = ('OUT=%s' % want) in out
    print(('OK   %s' % name) if ok else ('FAIL %s: want OUT=%r got %r' % (name, want, out[-200:])))
    if not ok:
        fails += 1


arm_scope('a NOTHING line carrying commits=0 is an empty own scope',
          'COMMIT_COORDINATES_NOTHING_TO_MEASURE reason=no commit between abc and HEAD commits=0 bad=0 unread=0', 'empty')
arm_scope('the same gate with commits=4 is not empty',
          'COMMIT_COORDINATES_OK commits=4 bad=0', 'nonempty')
arm_scope('a NOTHING line with no counter at all is not empty',
          'COMMIT_COORDINATES_NOTHING_TO_MEASURE reason=no base', 'nonempty')

print('checks=15 fails=%d' % fails)
print('PREPUSH_VERDICT_REFUSAL_TESTS_OK' if fails == 0 else 'PREPUSH_VERDICT_REFUSAL_TESTS_FAILED')
sys.exit(1 if fails else 0)
