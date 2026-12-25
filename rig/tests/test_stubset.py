#!/usr/bin/env python3
"""Unit checks for the stub set's identity and for the stub module directory's stamp.

    python3 rig/tests/test_stubset.py

Two facts have to be checkable without a toolchain:

  * a set's identity is its files' paths and bytes, so a name cannot stand in for it - on 2026-12-25
    `gor-stubs-20261226a` was `ff9326511ffb` in one clone and `430ae91a73f5` in the landed tree;
  * a measurement's set comes from the compiled modules' stamp, not from the argument - a run was handed
    modules built from the old set while `--stubs` named the new one, and printed the new set's name beside
    a number that belonged to the old set.
"""
from __future__ import annotations

import os
import pathlib
import sys
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "lib"))
from stubset import STALE, STAMP, read_stamp, set_identity, verify_stubmod  # noqa: E402


def make_set(root, files):
    for rel, text in files.items():
        p = pathlib.Path(root) / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text)


class Identity(unittest.TestCase):
    def test_same_bytes_same_identity(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            make_set(a, {"M/M.swift": "public class M {}\n"})
            make_set(b, {"M/M.swift": "public class M {}\n"})
            self.assertEqual(set_identity(a), set_identity(b))

    def test_same_length_different_bytes_differ(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            make_set(a, {"M/M.swift": "public class M {}\n"})
            make_set(b, {"M/M.swift": "public class N {}\n"})
            self.assertNotEqual(set_identity(a)[1], set_identity(b)[1])

    def test_a_metadata_file_changes_the_identity(self):
        # This is exactly the ff9326511ffb / 430ae91a73f5 split: same stub sources, different delta table.
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            for d in (a, b):
                make_set(d, {"M/M.swift": "public class M {}\n", "DELTA.tsv": "a\tb\n"})
            make_set(b, {"DELTA.tsv": "a\tc\n"})
            self.assertNotEqual(set_identity(a)[1], set_identity(b)[1])


class Stamp(unittest.TestCase):
    def test_no_stamp_is_refused(self):
        with tempfile.TemporaryDirectory() as setd, tempfile.TemporaryDirectory() as mod:
            make_set(setd, {"M/M.swift": "public class M {}\n"})
            ok, why = verify_stubmod(mod, setd)
            self.assertFalse(ok)
            self.assertIn("no %s" % STAMP, why)

    def test_stamp_from_another_set_is_refused_by_identity(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b, tempfile.TemporaryDirectory() as mod:
            make_set(a, {"M/M.swift": "public class M {}\n"})
            make_set(b, {"M/M.swift": "public class N {}\n"})
            sha = set_identity(a)[1]
            (pathlib.Path(mod) / STAMP).write_text("status=ok\nstubs=%s\nstubs_sha1=%s\n" % (a, sha))
            ok, why = verify_stubmod(mod, a)
            self.assertTrue(ok, why)
            ok, why = verify_stubmod(mod, b)
            self.assertFalse(ok)
            self.assertIn(sha, why)
            self.assertIn(set_identity(b)[1], why)

    def test_stale_is_refused_before_the_stamp_is_read(self):
        with tempfile.TemporaryDirectory() as setd, tempfile.TemporaryDirectory() as mod:
            make_set(setd, {"M/M.swift": "public class M {}\n"})
            (pathlib.Path(mod) / STALE).write_text("status=failed\nnote=stub set did not build: AppKit\n")
            ok, why = verify_stubmod(mod, setd)
            self.assertFalse(ok)
            self.assertIn("STALE", why)

    def test_stamp_without_identity_is_refused(self):
        with tempfile.TemporaryDirectory() as setd, tempfile.TemporaryDirectory() as mod:
            make_set(setd, {"M/M.swift": "public class M {}\n"})
            (pathlib.Path(mod) / STAMP).write_text("status=ok\nstubs=%s\n" % setd)
            ok, why = verify_stubmod(mod, setd)
            self.assertFalse(ok)
            self.assertIn("stubs_sha1", why)


if __name__ == "__main__":
    unittest.main(verbosity=2)
