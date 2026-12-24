#!/usr/bin/env python3
"""apptarget's exit code must carry the verdict it printed.

The gate's rc is the only thing the workflow reads (gor-update-chain.yml does `exit $rc`), so a run
that prints verdict=error and exits 0 is a green run with a line nobody reads. The old last line was
`return 0 if not any(True for _ in []) else 0`, which is 0 on both branches; these cases pin the rule
that replaced it.
"""

from __future__ import annotations

import importlib.machinery
import importlib.util
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
APPTARGET = os.path.join(os.path.dirname(HERE), "apptarget")


def load_apptarget():
    loader = importlib.machinery.SourceFileLoader("rig_apptarget", APPTARGET)
    spec = importlib.util.spec_from_loader("rig_apptarget", loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class VerdictRc(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = load_apptarget()

    def test_compiled_is_zero(self):
        self.assertEqual(self.m.verdict_rc(["compiled"]), 0)

    def test_green_is_zero(self):
        # Green means no product error and no platform error: stub gaps and ObjC selector sites are
        # declared on the line and do not redden the gate (owner, 2026-12-22).
        self.assertEqual(self.m.verdict_rc(["green"]), 0)

    def test_green_and_compiled_is_zero(self):
        self.assertEqual(self.m.verdict_rc(["compiled", "green"]), 0)

    def test_one_error_is_one(self):
        self.assertEqual(self.m.verdict_rc(["error"]), 1)

    def test_error_behind_a_green_is_still_one(self):
        self.assertEqual(self.m.verdict_rc(["green", "error"]), 1)

    def test_nothing_measured_is_two(self):
        # A run that produced no verdict measured nothing, and a run that measured nothing never
        # exits zero.
        self.assertEqual(self.m.verdict_rc([]), 2)


if __name__ == "__main__":
    unittest.main(verbosity=2)
