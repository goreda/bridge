"""BB11: the audio leg can never close the video path.

Reads the session source and the GorAVCore plan it uses, and pins the shape that makes the
audio leg a STATE instead of a gate. Linux only, no Swift toolchain: this is a source
contract, not a runtime run. The runtime half (does a real session present a first frame with
no output device) needs the Darwin shell and stays open until a Mac or a Swift toolchain runs
Tests/AudioLegDegradedTests.

Two directions, in one command:  --self-test  applies the reverts a careless change would
produce (the throw back, the decoder open unguarded, the clock kind dropped from the
snapshot, the status token copied, the pump start gone, the plan dropped from the manifest)
and requires EVERY one of them to turn its own check red. A check that cannot see its own
revert is not a check.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# The package is vendored under Packages/gorav in this repo (path dependency, source-lock +
# gorav-197d-pin.json); the test itself lives in the app tree's Tests/Structure.
PKG = ROOT / 'Packages/gorav'
SESSION = PKG / 'Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift'
PLAN = PKG / 'Sources/GorAVCore/AudioLegPlan.swift'
MANIFEST = PKG / 'Package.swift'
TESTS = PKG / 'Tests/AudioLegDegradedTests/AudioLegDegradedTests.swift'
STATUS = 'audio unavailable: video-only'


BLOCK = re.compile(r'(?ms)^            if let audio = AudioUnitSink\(\) \{.*?^            \}\n')


def audio_blocks(src):
    """Every `if let audio = AudioUnitSink() {` block, as (start, end, body) spans.

    Delimited by the block's own closing line - a 12-space `}` at the same indentation as the
    `if let` - instead of counting braces: this file has braces inside string literals and
    interpolations, and a brace counter silently closed the block 40 lines early (the first
    version of this test missed its own mutation because of exactly that)."""
    return [(m.start(), m.end(), m.group(0)) for m in BLOCK.finditer(src)]


def check_no_throw_in_audio_block(src):
    blocks = audio_blocks(src)
    if len(blocks) != 2:
        return ['expected 2 audio bring-up blocks, found %d' % len(blocks)]
    bad = []
    for n, (_, _, body) in enumerate(blocks):
        if re.search(r'(?m)^\s*throw\s', body):
            bad.append('block %d throws; the audio leg is a state, not a gate' % n)
    return bad


def check_absent_branch_sets_status(src):
    bad = []
    for n, (_, _, body) in enumerate(audio_blocks(src)):
        tail = body.rsplit('} else {', 1)
        if len(tail) != 2:
            bad.append('block %d has no else branch for the absent sink' % n)
            continue
        if 'audioUnavailableStatus = Self.videoOnlyStatus' not in tail[1]:
            bad.append('block %d else branch does not set videoOnlyStatus' % n)
    return bad


def check_decoder_open_guarded(src):
    bad = []
    opens = [m.start() for m in re.finditer(r'try await adec\.open\(', src)]
    if len(opens) != 2:
        return ['expected 2 adec.open sites, found %d' % len(opens)]
    for at in opens:
        window = src[max(0, at - 400):at]
        if 'var audioLegOpen = false' not in window:
            bad.append('adec.open at byte %d is not inside the guarded leg open' % at)
        if 'do {' not in window:
            bad.append('adec.open at byte %d has no do/catch around it' % at)
    if src.count('if audioLegOpen { self.adec = adec }') != 2:
        bad.append('self.adec is not guarded by audioLegOpen at both sites')
    if src.count('reason.hasPrefix("admission: ")') != 2:
        bad.append('the admission rethrow is missing at one of the two sites')
    if src.count('audioUnavailableStatus = Self.videoOnlyStatus\n            }') < 2:
        bad.append('a decoder-open catch does not degrade to videoOnlyStatus')
    return bad


def check_video_path_after_audio(src):
    """Each open path, on its own: the video open, the pump start and the first-frame watch
    sit AFTER its audio block, never inside it, and each path has its own."""
    bad = []
    blocks = audio_blocks(src)
    if len(blocks) != 2:
        return ['expected 2 audio bring-up blocks, found %d' % len(blocks)]
    for n, (start, end, body) in enumerate(blocks):
        for needed in ('decoder.open(', 'startPump()', 'startFirstFrameWatch()'):
            if needed in body:
                bad.append('block %d: %s is INSIDE the audio block' % (n, needed))
        path_end = blocks[n + 1][0] if n + 1 < len(blocks) else len(src)
        window = src[end:path_end]
        for needed in ('decoder.open(', 'startPump()', 'startFirstFrameWatch()'):
            if needed not in window:
                bad.append('block %d: %s is missing between this audio block and the next'
                           % (n, needed))
    for needed in ('startPump()', 'startFirstFrameWatch()'):
        if src.count(needed) < 2:
            bad.append('%s appears fewer than twice, so one path lost it' % needed)
    return bad


def check_status_single_source(src):
    bad = []
    if 'public static let videoOnlyStatus = AudioLegPlan.videoOnlyStatus' not in src:
        bad.append('videoOnlyStatus is not the plan token')
    if STATUS in src:
        bad.append('the status literal is still in the session; the token has two homes')
    return bad


def check_clock_kind_wired(src):
    bad = []
    if 'AudioLegPlan.clockKind(hasAudioMaster:' not in src:
        bad.append('pacingClockKind does not call AudioLegPlan.clockKind')
    if 'public var pacingClockKind: String?' not in src:
        bad.append('EmbeddedSnapshot has no pacingClockKind field')
    if 's.pacingClockKind = ' not in src:
        bad.append('snapshot() does not fill pacingClockKind')
    return bad


def check_plan_and_manifest(src, plan, manifest, tests):
    bad = []
    if not plan.exists():
        bad.append('Sources/GorAVCore/AudioLegPlan.swift is missing')
    else:
        p = plan.read_text()
        for token in ('videoOnlyStatus', 'func clockKind(hasAudioMaster', 'case videoOnly', 'case audioUnanchored'):
            if token not in p:
                bad.append('AudioLegPlan.swift lacks %r' % token)
    if not manifest.exists():
        bad.append('Package.swift is missing')
    else:
        m = manifest.read_text()
        if '"AudioLegPlan.swift"' not in m:
            bad.append('AudioLegPlan.swift is not in the GorAVCore manifest sources')
        if 'name: "AudioLegDegradedTests"' not in m:
            bad.append('the Linux test target is not in the manifest')
    if not tests.exists():
        bad.append('Tests/AudioLegDegradedTests is missing')
    return bad


CHECKS = [
    ('no-throw-in-audio-block', lambda s, p, m, t: check_no_throw_in_audio_block(s)),
    ('absent-branch-sets-status', lambda s, p, m, t: check_absent_branch_sets_status(s)),
    ('decoder-open-guarded', lambda s, p, m, t: check_decoder_open_guarded(s)),
    ('video-path-after-audio', lambda s, p, m, t: check_video_path_after_audio(s)),
    ('status-single-source', lambda s, p, m, t: check_status_single_source(s)),
    ('clock-kind-wired', lambda s, p, m, t: check_clock_kind_wired(s)),
    ('plan-and-manifest', check_plan_and_manifest),
]

# (mutation id, which check must catch it, how to build the mutated source)
MUTATIONS = [
    ('M1 throw restored in the absent branch', 'no-throw-in-audio-block',
     lambda s: s.replace('            } else {\n                audioUnavailableStatus = Self.videoOnlyStatus\n            }',
                         '            } else {\n                throw EmbeddedRefusal.audioRefused\n            }', 1)),
    ('M2 decoder open unguarded', 'decoder-open-guarded',
     lambda s: s.replace('if audioLegOpen { self.adec = adec }', 'self.adec = adec', 1)),
    ('M3 admission rethrow dropped', 'decoder-open-guarded',
     lambda s: s.replace('if case FFmpegSoftwareAudioDecoder.AudioOpenError.rejected(let reason) = error, reason.hasPrefix("admission: ") { throw error }', '', 1)),
    ('M4 snapshot loses the clock kind', 'clock-kind-wired',
     lambda s: s.replace('        s.pacingClockKind = clock == nil ? nil : pacingClockKind\n', '', 1)),
    ('M5 status token copied', 'status-single-source',
     lambda s: s.replace('public static let videoOnlyStatus = AudioLegPlan.videoOnlyStatus',
                         'public static let videoOnlyStatus = "audio unavailable: video-only"', 1)),
    ('M6 pump start removed', 'video-path-after-audio',
     lambda s: s.replace('            startPump()\n', '', 1)),
]


def run_checks(src):
    failures = {}
    for name, fn in CHECKS:
        try:
            problems = fn(src, PLAN, MANIFEST, TESTS)
        except Exception as ex:  # a check that cannot run is a red, never a pass
            problems = ['check raised %s: %s' % (type(ex).__name__, ex)]
        if problems:
            failures[name] = problems
    return failures


def main(argv):
    if not SESSION.exists():
        print('NOT_RUN: %s is not in this tree' % SESSION)
        return 2
    src = SESSION.read_text()
    if '--self-test' not in argv:
        failures = run_checks(src)
        for name, problems in sorted(failures.items()):
            for problem in problems:
                print('FAIL %s: %s' % (name, problem))
        print('audio-leg-gate %s (%d checks)' % ('PASS' if not failures else 'FAIL', len(CHECKS)))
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
    print('audio-leg-gate self-test %s (%d mutations)' % ('PASS' if ok and not baseline else 'FAIL',
                                                          len(MUTATIONS)))
    return 0 if ok and not baseline else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
