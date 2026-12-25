#!/usr/bin/env python3
"""Unit checks for the decisions module - the gate's decisions, runnable on Linux with no toolchain.

    python3 rig/tests/test_decisions.py

Every case below is a line that actually appeared in a verdict on 2026-12-25, not an invented shape. The
point of the file is item 4b: a gate must be able to fail for a named reason, and that reason must be
checkable without compiling a tree.
"""
from __future__ import annotations

import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
from decisions import delivery_disposition, red_class  # noqa: E402

# The excluded paths of the packet that produced run 1: one binary the source-only bundle left out.
EXCLUDED = ["tools/depth_analysis/kit/x2_tos_repro/tos_t3_row_flow_v3_goreda.mp4"]


class RedClass(unittest.TestCase):
    def test_packet_shape_is_packet(self):
        # run 1: architecture FAIL because the delivery file was one of the 551 excluded binaries.
        self.assertEqual(
            red_class("architecture", "FAIL",
                      "integrity-only exit 1: INTEGRITY delivery file missing: "
                      "tools/depth_analysis/kit/x2_tos_repro/tos_t3_row_flow_v3_goreda.mp4", EXCLUDED),
            "packet")

    def test_unbuilt_modules_are_unmeasured(self):
        # run 2: modules=14/17, so every typecheck number was measured on a tree the rig could not build.
        self.assertEqual(
            red_class("typecheck", "FAIL", "modules=14/17 stubbed=none; RED errors=1433", []), "unmeasured")

    def test_no_module_is_not_a_module_count(self):
        # a detail without modules=n/m does not establish that everything was built, so it is not product.
        self.assertEqual(red_class("typecheck", "FAIL", "RED errors=12", []), "product")

    def test_missing_module_in_a_test_target_is_unmeasured(self):
        self.assertEqual(
            red_class("testtarget", "FAIL", "targets clean=0 red=3 first=no such module 'gor'", []),
            "unmeasured")

    def test_stale_instrument_is_named_by_the_caller_not_by_the_rule(self):
        # portable is red because the harness in this packet predates its fix in a lane. The rule cannot see
        # that; only a caller naming the instrument's sha256 can, which is why it is a separate word.
        self.assertEqual(red_class("portable", "FAIL", "suites=20 pass=18 fail=1 red=MagnetPopularParse", []),
                         "product")

    def test_notrun_is_unmeasured(self):
        self.assertEqual(red_class("replay", "NOTRUN", "scenarios 19 no coverage 19", []), "unmeasured")


class DeliveryDisposition(unittest.TestCase):
    def results(self, **over):
        base = {
            "syntax": ("PASS", "files=77 pass=77"),
            "typecheck": ("PASS", "modules=17/17 owners[real=0 platform=9 objc=5 cascade=1]"),
            "testtarget": ("PASS", "targets clean=3 red=0"),
            "architecture": ("PASS", "integrity-only exit 0"),
            "portable": ("PASS", "suites=20 pass=20"),
            "replay": ("PASS", "scenarios 19 pass 19"),
        }
        base.update(over)
        return base

    def ctx(self, **over):
        base = {"appmod": "/tmp/appmod", "testtarget_reds": [], "update_path": ("PASS", "")}
        base.update(over)
        return base

    def test_clean_run_is_ready(self):
        ready, blocking, not_run = delivery_disposition(
            ["syntax", "typecheck", "testtarget", "architecture", "portable", "replay"],
            self.results(), self.ctx())
        self.assertTrue(ready, blocking)
        self.assertEqual(blocking, [])

    def test_real_product_errors_block(self):
        ready, blocking, _ = delivery_disposition(
            ["syntax", "typecheck"],
            self.results(typecheck=("FAIL", "modules=17/17 owners[real=3 platform=0]")), self.ctx())
        self.assertFalse(ready)
        self.assertTrue(any("typecheck" in b for b in blocking), blocking)

    def test_architecture_gap_blocks(self):
        ready, blocking, _ = delivery_disposition(
            ["syntax", "architecture"],
            self.results(architecture=("FAIL", "INTEGRITY delivery file missing: x.mp4")), self.ctx())
        self.assertFalse(ready)
        self.assertTrue(any("architecture" in b for b in blocking), blocking)

    def test_a_replay_with_no_records_blocks(self):
        # Ruling (main, 2026-12-25): an unmeasured stage blocks delivery whether it is one of six or the only
        # one that ran, so this holds with replay alone in the stage list.
        ready, blocking, _ = delivery_disposition(
            ["replay"], self.results(replay=("NOTRUN", "scenarios 19 no coverage 19")), self.ctx())
        self.assertFalse(ready)
        self.assertTrue(any("replay" in b for b in blocking), blocking)

    def test_a_line_without_the_real_count_blocks_rather_than_passing(self):
        ready, blocking, _ = delivery_disposition(
            ["typecheck"], self.results(typecheck=("PASS", "modules=17/17")), self.ctx())
        self.assertFalse(ready, "a PASS without owners[real] must not be read as zero product errors")
        self.assertTrue(any(b.startswith("TYPECHECK_NO_OWNERS") for b in blocking), blocking)


if __name__ == "__main__":
    unittest.main(verbosity=2)
