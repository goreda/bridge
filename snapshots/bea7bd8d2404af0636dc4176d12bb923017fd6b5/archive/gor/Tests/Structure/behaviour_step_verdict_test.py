"""BB13: the chrome-geometry case cannot report success without a measurement.

The defect this pins: run.py turned a harness COMPILE FAILURE into NOT_RUN whenever the
compiler said "cannot find 'X' in scope" (the generated main.swift slices a class body, so
members like spineChromeBounds are out of scope). The workflow maps exit 3 + a NOT_RUN line
to a green step, so a harness that never built shipped as success, and the receipt read as if
the behaviour had been measured.

The rule now: a build failure is a defect this tree owns, never a host limitation. NOT_RUN is
decided once, before the build, and only for a missing compiler. Success needs BOTH a compiled
artifact and this case's own PASS line, read from the binary's output.

What this test can and cannot see: it executes the decision function out of run.py and reads
the caller's structure, so it runs on Linux with no Swift. It does not run the real compiler;
the compile path itself is exercised by the workflow step.
"""
import ast
import re
import sys
from pathlib import Path

# The product tree is archive/gor in this repo, and this test lives in that tree's own
# Tests/Structure - so ROOT is the gor tree, not the repository root. The workflow file is at the
# repository root, found by walking up, so the test does not care which directory it is run from
# (a test whose answer depends on the caller's cwd is a trap: measured, an earlier cut of this
# file double-prefixed the path and reported NOT_RUN when run from the gor tree).
ROOT = Path(__file__).resolve().parents[2]
RUNPY = ROOT / 'Tests/ZoomChromeGeometry/run.py'


def _repo_root(start):
    for d in [start, *start.parents]:
        if (d / '.github/workflows/mac-compile.yml').is_file():
            return d
    return start


STEP_YML = _repo_root(ROOT) / '.github/workflows/mac-compile.yml'

COMPILE_FAIL_OUT = (
    "main.swift:23:16: error: cannot find 'spineChromeBounds' in scope\n"
    "precondition(rendered.minX >= 0)\n"
)
PASS_LINE = 'PASS 9 exact production OSD->chrome frame cases: zoom out/in/pan'


def load_verdict(src):
    """The decision function, parsed out of run.py and compiled on its own."""
    tree = ast.parse(src)
    fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == 'build_verdict'), None)
    if fn is None:
        return None
    ns = {'re': re}
    exec(compile(ast.Module(body=[fn], type_ignores=[]), '<run.py:build_verdict>', 'exec'), ns)
    return ns['build_verdict']


# Each row isolates ONE rule: a row that can be satisfied by a neighbouring check would hide
# the removal of this one (measured while writing it: two mutations survived because a second
# check masked them).
BEHAVIOUR = [
    ('compiled, artifact, PASS line', (0, '', True, PASS_LINE, 0), 'pass'),
    ('compiled but no artifact (a stale runnable would otherwise pass)', (0, '', False, PASS_LINE, 0), 'fail'),
    ('artifact, binary printed no PASS line', (0, '', True, '', 0), 'fail'),
    ('artifact, cases did not hold', (0, '', True, PASS_LINE, 1), 'fail'),
    ('compile failed on an unresolved member (the old NOT_RUN)', (1, COMPILE_FAIL_OUT, False, '', None), 'fail'),
    ('compile failed while a stale artifact and PASS line exist', (1, COMPILE_FAIL_OUT, True, PASS_LINE, 0), 'fail'),
    ('compile failed some other way', (1, 'error: something else broke', False, '', None), 'fail'),
]


def check_behaviour(src):
    fn = load_verdict(src)
    if fn is None:
        return ['run.py has no build_verdict: there is no single decision point for success']
    bad = []
    for label, args, want in BEHAVIOUR:
        try:
            got, detail = fn(*args)
        except Exception as ex:
            bad.append('%s raised %s: %s' % (label, type(ex).__name__, ex))
            continue
        if got != want:
            bad.append('%s: verdict %r, wanted %r (%s)' % (label, got, want, detail))
    return bad


def check_structure(src):
    bad = []
    if 'PASS_LINE = re.compile(' not in src:
        bad.append('no PASS_LINE pattern: the measurement line is not defined')
    if 'shutil.which(swiftc)' not in src:
        bad.append('the compiler is not probed, so a missing toolchain cannot be told from a build failure')
    exits = [m.start() for m in re.finditer(r'SystemExit\(3\)', src)]
    if len(exits) != 1:
        bad.append('expected exactly 1 NOT_RUN exit (the host check), found %d' % len(exits))
    build_at = src.find('build=subprocess.run')
    if build_at == -1:
        bad.append('no build call found')
    elif exits and exits[0] > build_at:
        bad.append('a NOT_RUN exit sits AFTER the build: a build result can still become a green')
    if 'unresolved' in src:
        bad.append('the unresolved-symbol laundering path is still in run.py')
    if "verdict=='pass'" not in src:
        bad.append('the success print is not gated on the verdict')
    if 'SystemExit(0)' in src:
        bad.append('an unconditional success exit exists')
    return bad


def step_body(text):
    start = text.find('- name: Chrome geometry cases (fast)')
    if start == -1:
        return ''
    end = text.find('\n      - name: ', start + 1)
    return text[start:end if end != -1 else len(text)]


def check_workflow(yml):
    if not yml.exists():
        return ['%s is missing' % yml]
    text = yml.read_text()
    body = step_body(text)
    if not body:
        return ['the chrome geometry step is gone from the workflow']
    bad = []
    if 'CHROME-GEOMETRY NOT_RUN' not in body or 'CHROME-GEOMETRY FAIL' not in body:
        bad.append('the step no longer separates NOT_RUN from FAIL')
    if '"$rc" -eq 3' not in body:
        bad.append('the step no longer keys NOT_RUN on exit 3')
    # ONE decision point: a verdict variable and one case statement, with an exit in every branch,
    # and no early green between the run and the verdict.
    case_at = body.find('case "$verdict" in')
    esac_at = body.find('esac', case_at if case_at != -1 else 0)
    if case_at == -1 or esac_at == -1:
        bad.append('the step has no single verdict/case decision point')
    else:
        block = body[case_at:esac_at]
        # Only real exit statements count: the comments in this step quote "exit 3" and
        # "exit code 1" as prose, and a naive substring count read them as branches (measured).
        exits = [l.strip() for l in block.splitlines() if l.strip().startswith('exit ')]
        if len(exits) != 3:
            bad.append('the verdict case has %d exits, expected 3 (not_run, fail, pass): %s'
                       % (len(exits), exits))
        for branch, want in (('not_run)', 'exit 0'), ('fail)', 'exit 1'), ('pass)', 'exit 0')):
            at = block.find(branch)
            if at == -1:
                bad.append('the %s branch is missing' % branch)
                continue
            chunk = block[at:block.find(';;', at) if block.find(';;', at) != -1 else len(block)]
            if want not in chunk:
                bad.append('the %s branch does not end in %s' % (branch, want))
        if 'CHROME-GEOMETRY PASS' not in block:
            bad.append('the pass branch prints no PASS line of its own')
        rc_at = body.find('rc=${PIPESTATUS[0]}')
        if rc_at == -1:
            bad.append('the step no longer captures the case exit code')
        elif any(l.strip().startswith('exit 0') for l in body[rc_at:case_at].splitlines()):
            bad.append('an exit 0 sits between the run and the verdict: a green without the decision')
    return bad


CHECKS = [
    ('decision-behaviour', lambda s, y: check_behaviour(s)),
    ('caller-structure', lambda s, y: check_structure(s)),
    ('workflow-step', lambda s, y: check_workflow(y)),
]

MUTATIONS = [
    ('M1 unresolved symbol laundered back into NOT_RUN', 'caller-structure',
     lambda s: s.replace(' verdict,detail=build_verdict(',
                         ' unresolved=re.findall(r"cannot find \'([A-Za-z_]\\w*)\' in scope",out)\n'
                         ' if unresolved: raise SystemExit(3)\n verdict,detail=build_verdict(', 1)),
    ('M2 build failure becomes pass', 'decision-behaviour',
     lambda s: s.replace("    if build_rc != 0:", "    if False:", 1)),
    ('M3 artifact check dropped', 'decision-behaviour',
     lambda s: s.replace("    if not artifact_exists:", "    if False:", 1)),
    ('M4 measurement check dropped', 'decision-behaviour',
     lambda s: s.replace("    if not measurement_line:", "    if False:", 1)),
    ('M5 pass branch removed (falls off the end)', 'workflow-step', 'YAML'),
]


def run_checks(src, yml=STEP_YML):
    failures = {}
    for name, fn in CHECKS:
        try:
            problems = fn(src, yml)
        except Exception as ex:
            problems = ['check raised %s: %s' % (type(ex).__name__, ex)]
        if problems:
            failures[name] = problems
    return failures


def main(argv):
    if not RUNPY.exists():
        print('NOT_RUN: %s is not in this tree' % RUNPY)
        return 2
    src = RUNPY.read_text()
    if '--self-test' not in argv:
        failures = run_checks(src)
        for name, problems in sorted(failures.items()):
            for problem in problems:
                print('FAIL %s: %s' % (name, problem))
        print('behaviour-step %s (%d checks)' % ('PASS' if not failures else 'FAIL', len(CHECKS)))
        return 1 if failures else 0
    ok = True
    for label, must_catch, mutate in MUTATIONS:
        if mutate == 'YAML':
            mutated, yml_src = src, STEP_YML.read_text()
            at = yml_src.find('            pass)')
            if at == -1:
                print('SELF-TEST FAIL %s: the pass branch is not there to remove' % label)
                ok = False
                continue
            end = yml_src.find('              ;;', at)
            yml_src = yml_src[:at] + yml_src[end + len('              ;;'):]
            yml_path = Path('/tmp/bb13-self-test-workflow.yml')
            yml_path.write_text(yml_src)
            failures = run_checks(mutated, yml_path)
            caught = must_catch in failures
            print('%s %s -> caught by %s' % ('SELF-TEST PASS' if caught else 'SELF-TEST FAIL',
                                             label, ', '.join(sorted(failures)) or 'nothing'))
            ok = ok and caught
            continue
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
    print('behaviour-step self-test %s (%d mutations)'
          % ('PASS' if ok and not baseline else 'FAIL', len(MUTATIONS)))
    return 0 if ok and not baseline else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
