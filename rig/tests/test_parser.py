#!/usr/bin/env python3
"""Parser and feed tests.

The fixture lines are real lines copied out of session 20260101-000000-0000
(build dc96dfb805f2), so the tests fail when the real log shapes stop parsing.
"""

from __future__ import annotations

import json
import os
import shutil
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "lib"))

import diag_parse as dp  # noqa: E402
import feed as feed_mod  # noqa: E402
import simulate as sim_mod  # noqa: E402

FIXTURE = os.path.join(HERE, "fixtures", "sample")


def records_of(surface, recs=None):
    recs = recs if recs is not None else dp.parse_package(FIXTURE)[0]
    return [r for r in recs if r["surface"] == surface]


class ParserTest(unittest.TestCase):
    def setUp(self):
        self.records, self.stats, self.sessions = dp.parse_package(FIXTURE)

    def test_session_and_build_resolved(self):
        (token, build), = self.sessions.items()
        self.assertRegex(token, r"^s-[0-9a-f]{8}$")
        self.assertEqual(build, "dc96dfb805f2")
        for rec in self.records:
            self.assertEqual(rec["session"], token)
            self.assertEqual(rec["build"], "dc96dfb805f2")

    def test_no_identifiers_in_records(self):
        blob = json.dumps(self.records)
        self.assertNotRegex(blob, r"\d{8}-\d{6}-[0-9a-f]{4,}")
        self.assertNotRegex(blob, r"[\w][\w.+()-]{6,}\.(mp4|mkv|mov)")
        self.assertNotIn("/Users/", blob)

    def test_plan_line(self):
        self.assertEqual(records_of("export.plan.codec", self.records)[0]["observed"]["value"], "x265")
        self.assertEqual(records_of("export.plan.raster", self.records)[0]["observed"]["value"], "1920x1040")

    def test_cost_row_components(self):
        recs = records_of("export.encode.libavcodec", self.records)
        self.assertTrue(recs and all(r["observed"]["unit"] == "ms/frame" for r in recs))
        derived = records_of("export.frame.sum_ms", self.records)
        self.assertTrue(derived and derived[0].get("derived"))

    def test_speed_row_units_are_stripped(self):
        fps = records_of("export.speed.fps", self.records)[0]["observed"]["value"]
        wall = records_of("export.frame.wall_ms", self.records)[0]["observed"]["value"]
        self.assertAlmostEqual(fps, 2.47, places=2)
        self.assertAlmostEqual(wall, 404.0, delta=0.2)

    def test_readback_tags(self):
        for tag in ("BK",):
            self.assertTrue(records_of(f"photon.readback.{tag}.shot", self.records))

    def test_no_unknown_structured_lines(self):
        self.assertEqual(sum(s["unknown"] for s in self.stats), 0)

    def test_masking(self):
        self.assertEqual(dp.mask("/Users/someuser/Movies/Some.Film.2026.1080p.mkv"),
                         "/Users/<user>/Movies/<media>.mkv")
        self.assertEqual(dp.mask("someuser"), "<user>")
        self.assertEqual(dp.session_token("20260101-000000-0000"), dp.session_token("20260101-000000-0000"))
        self.assertRegex(dp.session_token("20260101-000000-0000"), r"^s-[0-9a-f]{8}$")

    def test_unknown_line_is_counted(self):
        recs, stats = dp.parse_text(
            "GOR_DIAG_RECORD 12:00:00 brand-new-kind value=1\n", "gor_diag.log", "x")
        self.assertEqual(stats["unknown"], 1)


class FeedTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_feed_is_idempotent(self):
        first = feed_mod.feed(FIXTURE, self.tmp, quiet=True)
        second = feed_mod.feed(FIXTURE, self.tmp, quiet=True)
        self.assertGreater(first["new"], 0)
        self.assertEqual(second["new"], 0)
        self.assertGreater(second["duplicate"], 0)

    def test_unreadable_package_turns_red(self):
        pkg = os.path.join(self.tmp, "broken")
        os.makedirs(pkg)
        with open(os.path.join(pkg, "gor_diag.log"), "w") as fh:
            fh.write("totally new format\nnothing the parser knows\n")
        result = feed_mod.feed(pkg, os.path.join(self.tmp, "corpus"), quiet=True)
        self.assertTrue(result["red"])
        self.assertEqual(result["records"], 0)

    def test_format_change_with_structured_lines_turns_red(self):
        pkg = os.path.join(self.tmp, "changed")
        os.makedirs(pkg)
        with open(os.path.join(pkg, "gor_diag.log"), "w") as fh:
            fh.write('GOR_DIAG_RECORD 12:00:00 new-cost: alpha=1 beta=2\n')
        result = feed_mod.feed(pkg, os.path.join(self.tmp, "corpus"), quiet=True)
        self.assertTrue(result["red"])
        self.assertEqual(result["unknown"], 1)


class SimulatorTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        feed_mod.feed(FIXTURE, self.tmp, quiet=True)
        self.rows = sim_mod.load_corpus(self.tmp)
        self.index = sim_mod.by_surface(self.rows)

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_red_when_outside_range(self):
        res = sim_mod.run_scenarios(
            [{"id": "x", "surface": "export.frame.wall_ms", "expect": {"max": 100}}],
            self.index, False)
        self.assertEqual(res[0]["state"], "RED")

    def test_pass_when_inside_range(self):
        res = sim_mod.run_scenarios(
            [{"id": "x", "surface": "export.frame.wall_ms", "expect": {"max": 500}}],
            self.index, False)
        self.assertEqual(res[0]["state"], "PASS")

    def test_gap_when_no_record(self):
        res = sim_mod.run_scenarios(
            [{"id": "x", "surface": "vt.encode.opened", "expect": {"equals": "hevc_videotoolbox"}}],
            self.index, False)
        self.assertEqual(res[0]["state"], "GAP")
        self.assertEqual(res[0]["detail"], "no coverage")

    def test_contains(self):
        res = sim_mod.run_scenarios(
            [{"id": "x", "surface": "ffmpeg.build.encoders", "expect": {"contains": "videotoolbox"}}],
            self.index, False)
        self.assertEqual(res[0]["state"], "RED")


if __name__ == "__main__":
    unittest.main(verbosity=2)
