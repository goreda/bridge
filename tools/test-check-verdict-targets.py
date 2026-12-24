#!/usr/bin/env python3
"""Rule 195's negative test with ops' three inputs: listed+log green, listed+no log red, not listed red, no input NO_INPUT.

2026-12-24: the no-input case asserted exit 0 - the gate printed NO_INPUT and reported success while it could not read
any of its three inputs, which is the same shape as a gate behind a pipe. The post-image from the ops seat returns 3
there and its own proof shows both NO_INPUT lines with exit 3 when all three inputs are missing and VERDICT_TARGETS_OK
with exit 0 when they are present. This test now asserts the stronger contract; it was written to the old one.
"""
import pathlib
import subprocess
import sys
import tempfile

WF = "jobs:\n  t:\n    strategy:\n      matrix:\n        run_target:\n          - alpha\n          - beta\n"


def case(targets_in_wf, logs, verdict_targets, inputs=True):
    with tempfile.TemporaryDirectory() as d:
        p = pathlib.Path(d)
        (p / "wf.yml").write_text(targets_in_wf, encoding="utf-8")
        (p / "ci-logs").mkdir()
        for name in logs:
            (p / "ci-logs" / f"exec-{name}-abc123def456.log").write_text(f"{name}: ok\n", encoding="utf-8")
        (p / "run.log").write_text("".join(f"COMPILE_GATE compiled=1 suite=1 tests=9 target={t} verdict=PASS\n" for t in verdict_targets), encoding="utf-8")
        args = [sys.executable, str(pathlib.Path(__file__).resolve().parent / "check-verdict-targets.py"),
                "--verdict", str(p / ("run.log" if inputs else "absent.log")), "--workflow", str(p / "wf.yml"), "--ci-logs", str(p / "ci-logs")]
        return subprocess.run(args, capture_output=True, text=True)


def main():
    green = case(WF, ["alpha"], ["alpha"])
    no_log = case(WF, [], ["beta"])
    not_listed = case(WF, ["gamma"], ["gamma"])
    no_input = case(WF, [], [], inputs=False)
    ok = (green.returncode == 0 and no_log.returncode == 1 and "VERDICT_TARGET_NO_LOG beta" in no_log.stdout
          and not_listed.returncode == 1 and "VERDICT_TARGET_NOT_IN_WORKFLOW gamma" in not_listed.stdout
          and no_input.returncode == 3 and "VERDICT_TARGETS_NO_INPUT" in no_input.stdout)
    print(("PASS" if ok else "FAIL") + f" listed+log={green.returncode} listed-no-log={no_log.returncode} not-listed={not_listed.returncode} no-input={no_input.returncode}")
    print("TEST_VERDICT_TARGETS_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
