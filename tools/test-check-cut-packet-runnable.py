#!/usr/bin/env python3
"""The packet gate must fail on a packet with no run.sh and pass on one with it."""
import os
import pathlib
import subprocess
import sys
import tempfile

GATE = pathlib.Path(__file__).with_name("check-cut-packet-runnable.py")
fails = 0

with tempfile.TemporaryDirectory() as tmp:
    bare = pathlib.Path(tmp) / "packets" / "dia-20260101-0000" / "a-card-with-no-build"
    bare.mkdir(parents=True)
    (bare / "TASK.md").write_text("a task and nothing to run it\n")
    env = dict(os.environ, CUT_PACKET_RUNNABLE_DIRS=str(bare))
    r = subprocess.run([sys.executable, str(GATE)], capture_output=True, text=True, env=env)
    if r.returncode == 0 or "CUT_PACKET_RUNNABLE_RED" not in r.stdout:
        print("FAIL a packet with no run.sh was not refused")
        fails += 1

with tempfile.TemporaryDirectory() as tmp:
    good = pathlib.Path(tmp) / "packets" / "dia-20260101-0000" / "a-card-with-a-build"
    good.mkdir(parents=True)
    (good / "TASK.md").write_text("a task\n")
    (good / "run.sh").write_text("#!/bin/sh\nexit 0\n")
    env = dict(os.environ, CUT_PACKET_RUNNABLE_DIRS=str(good))
    r = subprocess.run([sys.executable, str(GATE)], capture_output=True, text=True, env=env)
    if r.returncode != 0 or "CUT_PACKET_RUNNABLE_OK measured=1" not in r.stdout:
        print("FAIL a packet with run.sh was refused or not counted")
        fails += 1

with tempfile.TemporaryDirectory() as tmp:
    task_only = pathlib.Path(tmp) / "packets" / "dia-20260101-0000" / "a-task-packet"
    task_only.mkdir(parents=True)
    (task_only / "TASK.md").write_text("a task\n")
    (task_only / "LANDING.txt").write_text("runnable=no reason=the lab writes the build\n")
    env = dict(os.environ, CUT_PACKET_RUNNABLE_DIRS=str(task_only))
    r = subprocess.run([sys.executable, str(GATE)], capture_output=True, text=True, env=env)
    if r.returncode != 0 or "CUT_PACKET_RUNNABLE_OK measured=1" not in r.stdout:
        print("FAIL a declared task packet was refused or not counted")
        fails += 1

print("test-check-cut-packet-runnable fails=%d" % fails)
sys.exit(1 if fails else 0)
