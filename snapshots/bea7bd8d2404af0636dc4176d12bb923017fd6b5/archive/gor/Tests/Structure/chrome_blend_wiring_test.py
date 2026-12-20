"""The Chrome contain blend step always says one of three things, and never nothing.

The case prints the one line that says what the blend did to the chrome:
`[CHROME-BLEND] fps=.. from=.. to=.. frames=.. maxstep=..px .. h=..`. For two days no such line
existed in any receipt, and no NOT_RUN line either: the receipt is compile evidence
(GOR_COMPILE_ONLY_SKIP_SUITE=1 builds the test targets and skips the suite), the step assumed a built
bundle, and silence was read as "nothing to report" (measured 2026-12-17, run 50137326748).

So the step has three honest outcomes and this test pins all three:
  - the measured line,
  - `CHROME-BLEND NOT_RUN reason=<why>` when it cannot run,
  - `CHROME-BLEND FAIL rc=..` when it ran and failed.
A fourth outcome - no line at all - is the defect.

This reads the workflow, because the step needs a Mac to execute and the wiring is what went wrong.
MUTATIONS name the ways the wiring can rot; --self-test proves each one turns this test red.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]          # the gor tree
WORKFLOW = ROOT.parents[1] / '.github/workflows/mac-compile.yml'

MUTATIONS = [
    {'file': '.github/workflows/mac-compile.yml',
     'find': 'echo "CHROME-BLEND NOT_RUN reason=test-target-not-built rc=$build_rc log=ci-logs/chrome-blend-$SHA12.log"',
     'replace': 'true',
     'why': 'the test-target-not-built path stops printing its NOT_RUN line'},
    {'file': '.github/workflows/mac-compile.yml',
     'find': 'echo "CHROME-BLEND NOT_RUN reason=swift-unavailable"',
     'replace': 'true',
     'why': 'the swift-unavailable path stops printing its NOT_RUN line'},
    {'file': '.github/workflows/mac-compile.yml',
     'find': '--filter ChromeContainBlendTests',
     'replace': '--filter ChromeContainBlendTestsDisarmed',
     'why': 'the step no longer runs the case it exists to run'},
]

# Every reason the step may state. A reason that disappears is a silent path back.
REASONS = ['test-file-missing', 'swift-unavailable', 'no-build-tree',
           'test-target-not-built', 'toolchain-has-no-skip-build',
           'case-passed-without-a-CHROME-BLEND-line']


def step_text():
    text = WORKFLOW.read_text()
    start = text.index('- name: Chrome contain blend case')
    end = text.index('- name:', start + 10)
    return text[start:end]


def problems():
    bad = []
    try:
        body = step_text()
    except ValueError:
        return ['the "Chrome contain blend case" step is not in the workflow']
    if 'id: chrome_blend' not in body:
        bad.append('the step lost its id, so no later step can name its result')
    if 'if: always()' not in body:
        bad.append('the step is no longer if: always(), so a red earlier step hides it')
    if not re.search(r'--filter ChromeContainBlendTests(\s|$)', body):
        bad.append('the step does not run the ChromeContainBlendTests case')
    if '--skip-build' not in body:
        bad.append('the step no longer reuses the receipt\'s build (--skip-build)')
    if '--build-tests' not in body:
        bad.append('the step has no path that builds the test target when the bundle is absent')
    for reason in REASONS:
        # The stdout line, not the step-summary copy: a reason that survives only in the summary is a reason
        # nobody reads in the log. Measured pattern from 2026-12-19: the same text is printed twice, so a
        # mutation that removes one print leaves the other to satisfy a looser check.
        if not re.search(r'^\s*echo "CHROME-BLEND NOT_RUN reason=' + re.escape(reason), body, re.M):
            bad.append('no NOT_RUN line on stdout for reason=' + reason)
    if '[CHROME-BLEND]' not in body and r'\[CHROME-BLEND\]' not in body:
        bad.append('the step never looks for the measured line')
    if 'CHROME-BLEND FAIL rc=' not in body:
        bad.append('the step has no FAIL line for a case that ran and failed')
    # Every exit in the step must be preceded by a CHROME-BLEND line: count the exits and the prints.
    exits = len(re.findall(r'^\s+exit \d', body, re.M))
    prints = len(re.findall(r'^\s*echo "CHROME-BLEND', body, re.M)) + len(re.findall(r'printf .%s\\n. "\$line"', body))
    if prints < exits:
        bad.append('the step has %d exits and only %d CHROME-BLEND prints: at least one exit is silent' % (exits, prints))
    return bad


def main(argv):
    if '--self-test' in argv:
        bad = problems()
        if bad:
            print('SELFTEST_FAIL the unmutated workflow already fails: ' + bad[0])
            return 1
        caught = 0
        for m in MUTATIONS:
            target = ROOT.parents[1] / m['file']
            original = target.read_text()
            if m['find'] not in original:
                print('SELFTEST_FAIL mutation does not apply: ' + m['why'])
                return 1
            try:
                target.write_text(original.replace(m['find'], m['replace'], 1))
                if problems():
                    caught += 1
                else:
                    print('SELFTEST_FAIL stayed green on: ' + m['why'])
                    return 1
            finally:
                target.write_text(original)
        print('SELFTEST_OK mutations=%d caught=%d' % (len(MUTATIONS), caught))
        return 0
    bad = problems()
    for b in bad:
        print('FAIL ' + b)
    print('chrome-blend wiring %s' % ('FAIL' if bad else 'PASS'))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
