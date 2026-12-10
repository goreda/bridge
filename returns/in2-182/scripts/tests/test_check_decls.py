"""Unit tests for scripts/check-decls.py (card in2-182).

The tool's filename carries a hyphen, so it is loaded by path with importlib
(the same pattern inputs/199h uses for tools/architecture.py). Fixtures are
mini-trees under fixtures/decls; dump-package is unavailable there, which
exercises the Sources/ fallback on purpose. No network, no swift build.
"""
import contextlib
import importlib.util
import io
import pathlib
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / 'scripts' / 'check-decls.py'
FIXTURES = pathlib.Path(__file__).resolve().parent / 'fixtures' / 'decls'

spec = importlib.util.spec_from_file_location('check_decls', SCRIPT)
cd = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cd)


def run_dup(root):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        findings, _, _ = cd.mode_dup(str(root))
    return findings, buf.getvalue()


class TestDeclParsing(unittest.TestCase):
    def test_parse_kinds_and_cases(self):
        decls = cd.parse_decls(str(FIXTURES / 'clean' / 'Sources' / 'FixA' / 'a.swift'))
        names = {(d[0], d[1]) for d in decls}
        self.assertIn(('struct', 'FixAlpha'), names)
        self.assertIn(('enum', 'FixChoice'), names)
        self.assertIn(('func', 'fixHelper'), names)
        self.assertIn(('case', 'FixChoice.one'), names)
        self.assertIn(('case', 'FixChoice.two'), names)

    def test_split_cases(self):
        self.assertEqual(cd.split_cases('a, b(Int), c = 3'), ['a', 'b', 'c'])

    def test_allowlist(self):
        self.assertTrue(cd.allowlisted('String'))
        self.assertTrue(cd.allowlisted('NSSomething'))
        self.assertTrue(cd.allowlisted('MTLDevice'))
        self.assertFalse(cd.allowlisted('FixAlpha'))


class TestDupMode(unittest.TestCase):
    def test_clean_fixture_passes(self):
        findings, out = run_dup(FIXTURES / 'clean')
        self.assertEqual(findings, [])
        self.assertIn('DUP target FixA:', out)

    def test_duplicate_struct_flagged_with_both_sites(self):
        findings, _ = run_dup(FIXTURES / 'dup-struct')
        self.assertTrue(any('DUP struct FixAlpha' in f for f in findings))
        self.assertTrue(any('a.swift:3' in f and 'b.swift:1' in f for f in findings))

    def test_duplicate_func_signature_flagged(self):
        findings, _ = run_dup(FIXTURES / 'dup-func')
        self.assertTrue(any('DUP func fixHelper' in f for f in findings))

    def test_guarded_pair_is_not_a_duplicate(self):
        findings, out = run_dup(FIXTURES / 'guarded')
        self.assertEqual(findings, [])
        self.assertIn('guarded pair, not duplicate: FixGuarded', out)

    def test_duplicate_target_name_in_package_swift(self):
        findings = cd.pkg_text_checks(str(FIXTURES / 'dup-target'))
        self.assertTrue(any('duplicate target name' in f and 'FixA' in f for f in findings))

    def test_duplicate_dependency_line_in_package_swift(self):
        findings = cd.pkg_text_checks(str(FIXTURES / 'dup-dependency'))
        self.assertTrue(any('duplicate dependency entry "FixB"' in f for f in findings))


class TestMissingPieces(unittest.TestCase):
    def test_collect_all_type_names_includes_nested(self):
        names = cd.collect_all_type_names(str(FIXTURES / 'mac-missing'))
        self.assertIn('FixMacShell', names)
        self.assertNotIn('UndefinedFixtureType', names)

    def test_mac_only_closure(self):
        deps = {'shell-mac-test': {'GorAVMacShell'}, 'GorAVMacShell': set(), 'plain': set()}
        self.assertTrue(cd.mac_only_closure('shell-mac-test', deps, {}))
        self.assertFalse(cd.mac_only_closure('plain', deps, {}))

    def test_classify_build_error(self):
        self.assertEqual(cd.classify_build_error("x libavformat/avformat.h y"),
                         'missing FFmpeg headers on Linux')
        self.assertIn('real MISSING candidate',
                      cd.classify_build_error("error: cannot find 'Foo' in scope"))


class TestEndToEnd(unittest.TestCase):
    def run_tool(self, *args):
        return subprocess.run([sys.executable, str(SCRIPT), *args],
                              capture_output=True, text=True, timeout=120)

    def test_dup_flag_clean_exits_0(self):
        r = self.run_tool('--dup', '--root', str(FIXTURES / 'clean'))
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn('PASS: 0 unresolved | DUP ', r.stdout)

    def test_dup_flag_violation_exits_nonzero(self):
        r = self.run_tool('--dup', '--root', str(FIXTURES / 'dup-struct'))
        self.assertNotEqual(r.returncode, 0)
        self.assertIn('UNRESOLVED: DUP struct FixAlpha', r.stdout)
        self.assertIn('FAIL: 1 unresolved | DUP ', r.stdout)

    def test_dup_flag_dependency_violation(self):
        r = self.run_tool('--dup', '--root', str(FIXTURES / 'dup-dependency'))
        self.assertNotEqual(r.returncode, 0)
        self.assertIn('duplicate dependency entry "FixB"', r.stdout)

    def test_guarded_fixture_exits_0(self):
        r = self.run_tool('--dup', '--root', str(FIXTURES / 'guarded'))
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)


class TestSummaryLine(unittest.TestCase):
    """Regression for the in2-182 desk revise: the summary line carries the coverage
    split, so a PASS can never read as full coverage over a half-built tree."""

    def test_desk_line_clean_tree_shape(self):
        built = ['t%02d' % i for i in range(63)]
        not_built = {'CFFmpeg': 'error: No target named CFFmpeg'}
        for i in range(56):
            not_built['dep%02d' % i] = 'dependency CFFmpeg (error: No target named CFFmpeg)'
        line = cd.summary_line('all', 0, dup_targets=120, built=built, not_built=not_built)
        self.assertEqual(
            'PASS: 0 unresolved | DUP 120 targets | MISSING 63 built, 57 not built, root CFFmpeg',
            line)

    def test_missing_only_with_failures(self):
        line = cd.summary_line('missing', 2, built=['a'],
                               not_built={'CFFmpeg': 'err', 'B': 'dependency CFFmpeg (err)'})
        self.assertEqual('FAIL: 2 unresolved | MISSING 1 built, 2 not built, root CFFmpeg', line)

    def test_dup_only(self):
        self.assertEqual('PASS: 0 unresolved | DUP 5 targets',
                         cd.summary_line('dup', 0, dup_targets=5))

    def test_multiple_roots_plural_and_cap(self):
        nb = {r: 'own error' for r in ('A', 'B', 'C', 'D', 'E')}
        line = cd.summary_line('missing', 0, built=[], not_built=nb)
        self.assertIn('roots A, B, C +2 more', line)

    def test_all_mode_end_to_end_on_fixture(self):
        # Works whether or not dump-package is available: either way the combined
        # line must carry both coverage splits and never a bare PASS.
        r = subprocess.run([sys.executable, str(SCRIPT), '--mode', 'all',
                            '--root', str(FIXTURES / 'clean')],
                           capture_output=True, text=True, timeout=120)
        import re
        self.assertRegex(r.stdout,
            r'(?m)^(PASS|FAIL): \d+ unresolved \| DUP \d+ targets \| MISSING \d+ built, \d+ not built')


if __name__ == '__main__':
    unittest.main()
