#!/usr/bin/env python3
"""Unit checks for the stub set's build order - the property, not a ritual order for one set.

    python3 rig/tests/test_stub_order.py

A stub set is data. What has to hold for every set is that the builder reads the order out of the files:
any set whose imports form a DAG builds, and a set whose imports form a cycle is refused by name instead
of being built in whatever order the walk happened to produce (main, 2026-12-25).

The cases below are the two shapes that matter, plus the set that failed on the other seat's box:
`stubs-20261226a` @_exported-imports CoreFoundation from eleven files and has no such module, which is a
missing module, not an order - and `stubs-20261226b` is the same set with that module added.
"""
from __future__ import annotations

import importlib.machinery
import importlib.util
import os
import pathlib
import sys
import unittest

HERE = pathlib.Path(__file__).resolve().parent
APPTARGET = HERE.parent / "apptarget"


def load_apptarget():
    loader = importlib.machinery.SourceFileLoader("apptarget_under_test", str(APPTARGET))
    spec = importlib.util.spec_from_loader("apptarget_under_test", loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class StubOrder(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.at = load_apptarget()

    def test_dag_is_ordered_dependencies_first(self):
        edges = {"AppKit": {"CoreGraphics", "CoreFoundation"}, "CoreGraphics": {"CoreFoundation"},
                 "CoreFoundation": set()}
        order, cycle = self.at.stub_build_order(edges)
        self.assertIsNone(cycle)
        self.assertEqual(len(order), 3)
        self.assertLess(order.index("CoreFoundation"), order.index("CoreGraphics"))
        self.assertLess(order.index("CoreGraphics"), order.index("AppKit"))

    def test_two_module_cycle_is_refused_by_name(self):
        order, cycle = self.at.stub_build_order({"Alpha": {"Beta"}, "Beta": {"Alpha"}})
        self.assertEqual(order, [])
        self.assertEqual(cycle, ["Alpha", "Beta", "Alpha"])

    def test_self_import_is_a_cycle(self):
        order, cycle = self.at.stub_build_order({"Alpha": {"Alpha"}})
        self.assertEqual(order, [])
        self.assertEqual(cycle, ["Alpha", "Alpha"])

    def test_declared_imports_reads_exported_and_kind_prefixed_forms(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            p = pathlib.Path(d) / "AppKit.swift"
            p.write_text("@_exported import CoreFoundation\n"
                         "import struct CoreGraphics.CGFloat\n"
                         "import Foundation\n"
                         "// import Commented\n")
            self.assertEqual(self.at.declared_imports([p]), {"CoreFoundation", "CoreGraphics", "Foundation"})

    def test_the_real_sets_resolve_and_the_old_one_shows_the_missing_module(self):
        stubs = HERE.parent / "swift-check"
        new = stubs / "stubs-20261226b"
        if not new.is_dir():
            self.skipTest("stubs-20261226b is not in this tree")
        mods = {f.stem: [str(f)] for f in sorted(new.glob("*/*.swift")) if f.stem == f.parent.name}
        imports = {n: self.at.declared_imports(fs) & set(mods) - {n} for n, fs in mods.items()}
        order, cycle = self.at.stub_build_order(imports)
        self.assertIsNone(cycle)
        self.assertEqual(sorted(order), sorted(mods))
        # Every file that imports CoreFoundation must come after it.
        self.assertLess(order.index("CoreFoundation"), order.index("AppKit"))
        old = stubs / "stubs-20261226a"
        if old.is_dir():
            self.assertFalse((old / "CoreFoundation").is_dir(),
                             "stubs-20261226a must stay as it was measured: no CoreFoundation")


if __name__ == "__main__":
    unittest.main(verbosity=2)
