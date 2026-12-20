#!/usr/bin/env python3
"""suite-verdicts.py - one verdict per suite, and a timeout that is not called a failure.

Why this exists: the compile-only bound (GOR_COMPILE_ONLY_TEST_LIMIT, default 2400 s in build.sh:4364) is a
default, not a ceiling. When it hits, the whole-suite run stops and names the suite that was still
running; that suite is UNMEASURED, not failed. A report that files it under "failed" turns a bound
into a defect and sends someone to fix code that was never run.

This runner takes the suites by name, runs each one on its own with its own bound, and prints one
line per suite:

    SUITE <name> verdict=PASS secs=<n>
    SUITE <name> verdict=FAIL secs=<n> rc=<n>
    SUITE <name> verdict=TIMEOUT secs=<n> limit=<n>     # stopped at the bound: no claim either way

then one summary line and an exit code that keeps the three apart:

    SUITE_VERDICTS suites=N pass=P fail=F timeout=T

Exit: 0 every suite passed, 1 at least one suite failed, 3 no failure but at least one timeout
(the run is incomplete, and incomplete is not green).

Usage, the seven suites a 900 s bound once reported as failed:

    python3 tools/suite-verdicts.py --limit 2400 \
        ExportAsSeenChecks ExportJobRunnerChecks ExportRunConstructionChecks ExportTransferRuleTests \
        OwnedPlayerSocketChecks PhotonDistanceModelNativeTests PhotonFontResourceTests

--cmd overrides the test command (default: `swift test`), so the classification can be tested without a
toolchain. The suite name is appended as `--filter <name>`; --package-path and --scratch-path are passed
through before it.
"""
import argparse
import os
import signal
import subprocess
import sys
import time


def run_one(cmd, package_path, scratch_path, suite, limit):
    argv = list(cmd)
    if package_path:
        argv += ['--package-path', package_path]
    if scratch_path:
        argv += ['--scratch-path', scratch_path]
    argv += ['--skip-build', '--filter', suite]
    started = time.time()
    proc = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, start_new_session=True)
    try:
        out = proc.communicate(timeout=limit)[0]
        secs = time.time() - started
        if proc.returncode == 0:
            return 'PASS', secs, 0, out
        return 'FAIL', secs, proc.returncode, out
    except subprocess.TimeoutExpired:
        # The bound is the runner's, and the runner owns the whole group: a test binary that ignores
        # SIGTERM must not keep the step alive after the bound.
        try:
            os.killpg(proc.pid, signal.SIGTERM)
        except OSError:
            pass
        try:
            out = proc.communicate(timeout=10)[0]
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            out = proc.communicate()[0]
        return 'TIMEOUT', time.time() - started, 124, out or ''


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('suites', nargs='+', help='suite names, as swift test --filter takes them')
    ap.add_argument('--limit', type=int, default=2400, help='per-suite bound in seconds (default 2400)')
    ap.add_argument('--package-path', default='archive/gor')
    ap.add_argument('--scratch-path', default='archive/gor/.build')
    ap.add_argument('--cmd', default='swift test', help='the test command (default: swift test)')
    ap.add_argument('--log-dir', default='', help='write each suite\'s output to <dir>/<suite>.log')
    a = ap.parse_args(argv)
    cmd = a.cmd.split()
    counts = {'PASS': 0, 'FAIL': 0, 'TIMEOUT': 0}
    for suite in a.suites:
        verdict, secs, rc, out = run_one(cmd, a.package_path, a.scratch_path, suite, a.limit)
        counts[verdict] += 1
        if a.log_dir:
            os.makedirs(a.log_dir, exist_ok=True)
            with open(os.path.join(a.log_dir, suite + '.log'), 'w', encoding='utf-8') as f:
                f.write(out)
        if verdict == 'PASS':
            print('SUITE %s verdict=PASS secs=%.1f' % (suite, secs))
        elif verdict == 'FAIL':
            print('SUITE %s verdict=FAIL secs=%.1f rc=%d' % (suite, secs, rc))
        else:
            # Deliberately no "fail" in this line: a suite stopped at the bound has not run to a verdict.
            print('SUITE %s verdict=TIMEOUT secs=%.1f limit=%d' % (suite, secs, a.limit))
        sys.stdout.flush()
    print('SUITE_VERDICTS suites=%d pass=%d fail=%d timeout=%d'
          % (len(a.suites), counts['PASS'], counts['FAIL'], counts['TIMEOUT']))
    if counts['FAIL']:
        return 1
    if counts['TIMEOUT']:
        return 3
    return 0


if __name__ == '__main__':
    sys.exit(main())
