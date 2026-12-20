"""BB12: the pin count a Mac run cannot give us.

Reads the audio decoder source and the Linux test that measures it. The claim under test is
"two consecutive degraded opens leave the pin count where they found it", and it must be
answerable on Linux: a degraded open drops the decoder instance, and a pin lives exactly as
long as that instance, so a process-wide counter that follows the instance is the whole proof.

The session half (the audio decoder is stored only when its leg actually opened) lives in
GorAVEmbeddedSession and is pinned by Tests/Structure/audio_leg_cannot_gate_video_test.py
(BB11). This file pins the half that does not need the session: the counter exists, it is
process-wide, it moves on pin, and it comes back in deinit, where the pins die.

Two directions in one command: --self-test applies the reverts a careless change would produce
and requires every one of them to turn its own check red.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PKG = ROOT / 'Packages/gorav'
DECODER = PKG / 'Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift'
TEST = PKG / 'Tests/PinLifecycleTests/PinLifecycleTests.swift'
MANIFEST = PKG / 'Package.swift'


def check_counter_is_process_wide(src):
    bad = []
    if 'private static var storedLivePins = 0' not in src:
        bad.append('the counter has no process-wide stored value')
    if 'public static var livePinCount: Int' not in src:
        bad.append('livePinCount is not a static read-only accessor')
    if 'livePinLock.lock()' not in src:
        bad.append('the counter is not lock-guarded')
    if re.search(r'(?m)^\s*(?:private )?var storedLivePins', src):
        bad.append('storedLivePins is instance state, so the count is per decoder, not per process')
    return bad


def check_increment_on_pin(src):
    bad = []
    appends = re.findall(r'pinnedRoots\.append\(u\)[^\n]*', src)
    if len(appends) != 1:
        bad.append('expected exactly 1 pinnedRoots.append site, found %d' % len(appends))
    elif 'Self.notePins(1)' not in appends[0]:
        bad.append('the pin is appended without a counter increment')
    if 'Self.notePins(1)' not in src:
        bad.append('nothing increments the counter')
    return bad


def check_decrement_in_deinit(src):
    bad = []
    at = src.find('deinit {')
    if at == -1:
        return ['the decoder has no deinit, so nothing releases the count']
    body = src[at:at + 1600]
    if 'Self.notePins(-self.pinnedRoots.count)' not in body:
        bad.append('deinit does not return this instance\'s pins to the counter')
    return bad


def check_swift_test_has_a_positive_control(src, test_path):
    bad = []
    if not test_path.exists():
        return ['Tests/PinLifecycleTests/PinLifecycleTests.swift is missing']
    t = test_path.read_text()
    if 'livePinCount, baseline + 1' not in t:
        bad.append('the test never asserts an ELEVATED count, so a stuck-at-baseline counter would pass')
    if t.count('livePinCount, baseline,') < 3:
        bad.append('the test does not assert the return to baseline in both rounds and at the end')
    if 'for round in 1...2' not in t:
        bad.append('the test does not run two consecutive dropped decoders')
    if 'import GorAVFFmpegAdapter' not in t:
        bad.append('the test does not import the adapter module')
    if 'WRITTEN, NOT RUN' not in t:
        bad.append('the test does not carry its not-run marker')
    return bad


def check_manifest(manifest):
    if not manifest.exists():
        return ['Package.swift is missing']
    m = manifest.read_text()
    bad = []
    if 'name: "PinLifecycleTests"' not in m:
        bad.append('the PinLifecycleTests target is not declared')
    if 'path: "Tests/PinLifecycleTests"' not in m:
        bad.append('the target path is not declared')
    return bad


CHECKS = [
    ('counter-process-wide', lambda s, t, m: check_counter_is_process_wide(s)),
    ('increment-on-pin', lambda s, t, m: check_increment_on_pin(s)),
    ('decrement-in-deinit', lambda s, t, m: check_decrement_in_deinit(s)),
    ('test-has-positive-control', lambda s, t, m: check_swift_test_has_a_positive_control(s, t)),
    ('manifest-declares-target', lambda s, t, m: check_manifest(m)),
]

MUTATIONS = [
    ('M1 pin appended without a count', 'increment-on-pin',
     lambda s: s.replace('pinnedRoots.append(u); Self.notePins(1)', 'pinnedRoots.append(u)', 1)),
    ('M2 deinit stops returning the count', 'decrement-in-deinit',
     lambda s: s.replace('            Self.notePins(-self.pinnedRoots.count)\n', '', 1)),
    ('M3 counter made instance state', 'counter-process-wide',
     lambda s: s.replace('private static var storedLivePins = 0', 'private var storedLivePins = 0', 1)),
]


def run_checks(src, test_path=TEST, manifest=MANIFEST):
    failures = {}
    for name, fn in CHECKS:
        try:
            problems = fn(src, test_path, manifest)
        except Exception as ex:  # a check that cannot run is red, never a pass
            problems = ['check raised %s: %s' % (type(ex).__name__, ex)]
        if problems:
            failures[name] = problems
    return failures


def main(argv):
    if not DECODER.exists():
        print('NOT_RUN: %s is not in this tree' % DECODER)
        return 2
    src = DECODER.read_text()
    if '--self-test' not in argv:
        failures = run_checks(src)
        for name, problems in sorted(failures.items()):
            for problem in problems:
                print('FAIL %s: %s' % (name, problem))
        print('pin-lifecycle %s (%d checks)' % ('PASS' if not failures else 'FAIL', len(CHECKS)))
        return 1 if failures else 0
    ok = True
    for label, must_catch, mutate in MUTATIONS:
        mutated = mutate(src)
        if mutated == src:
            print('SELF-TEST FAIL %s: the mutation did not apply' % label)
            ok = False
            continue
        failures = run_checks(mutated)
        caught = must_catch in failures
        print('%s %s -> caught by %s' % ('SELF-TEST PASS' if caught else 'SELF-TEST FAIL',
                                         label, ', '.join(sorted(failures)) or 'nothing'))
        ok = ok and caught
    baseline = run_checks(src)
    print('%s unmutated baseline is %s' % ('SELF-TEST PASS' if not baseline else 'SELF-TEST FAIL',
                                           'green' if not baseline else 'red: %s' % sorted(baseline)))
    print('pin-lifecycle self-test %s (%d mutations)'
          % ('PASS' if ok and not baseline else 'FAIL', len(MUTATIONS)))
    return 0 if ok and not baseline else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
