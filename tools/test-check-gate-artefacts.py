#!/usr/bin/env python3
"""Two directions for the gate registry: the real one is complete, and a gate that precut runs with no row fails.

The registry is only worth having if forgetting it is loud. The second direction is the one that matters: a new gate added to
precut.sh must not be able to land without saying where its verdict lives, because the reader who cannot find a verdict reads
a 404 and calls a true gate missing.
"""
import os
import pathlib
import subprocess
import sys
import tempfile

CHECK = pathlib.Path(__file__).resolve().parent / "check-gate-artefacts.py"


def run(env=None):
    e = dict(os.environ)
    e.update(env or {})
    return subprocess.run([sys.executable, str(CHECK)], capture_output=True, text=True, env=e)


def main():
    ok = True
    real = run()
    step_ok = real.returncode == 0 and "GATE_ARTEFACTS_OK" in real.stdout
    print(("PASS" if step_ok else "FAIL") + f" the-real-registry-is-complete={real.returncode}")
    ok = ok and step_ok

    with tempfile.TemporaryDirectory() as d:
        d = pathlib.Path(d)
        (d / "precut.sh").write_text("python3 tools/check-a-thing.py || fail=1\n"
                                     "python3 tools/check-an-unrecorded-thing.py || fail=1\n")
        (d / "registry.tsv").write_text(
            "gate\truns_in\tartefact_repo\tartefact_path\twritten_at_ref\tnote\treader_gets_it\n"
            "tools/check-a-thing.py\tprecut.sh\t-\tstdout\tthe run\tprints its verdict\t"
            "the precut run's own log, by its run id\n")
        missing = run({"GATE_ARTEFACT_PRECUT": str(d / "precut.sh"),
                       "GATE_ARTEFACT_REGISTRY": str(d / "registry.tsv")})
        step_ok = (missing.returncode == 1 and "check-an-unrecorded-thing.py" in missing.stdout
                   and "GATE_ARTEFACTS_RED" in missing.stdout)
        print(("PASS" if step_ok else "FAIL") + f" a-gate-with-no-row-is-red={missing.returncode}")
        ok = ok and step_ok

        (d / "registry2.tsv").write_text(
            "gate\truns_in\tartefact_repo\tartefact_path\twritten_at_ref\tnote\treader_gets_it\n"
            "tools/check-a-thing.py\tprecut.sh\t-\tstdout\tthe run\tprints its verdict\t"
            "the precut run's own log, by its run id\n"
            "tools/check-an-unrecorded-thing.py\tprecut.sh\tinstinct\tdocs/x.txt\t\tnothing said\t"
            "fetch it from the repo at main\n")
        silent = run({"GATE_ARTEFACT_PRECUT": str(d / "precut.sh"),
                      "GATE_ARTEFACT_REGISTRY": str(d / "registry2.tsv")})
        step_ok = (silent.returncode == 1 and "which ref it is written at" in silent.stdout)
        print(("PASS" if step_ok else "FAIL") + f" a-repo-artefact-with-no-ref-is-red={silent.returncode}")
        ok = ok and step_ok

        (d / "registry3.tsv").write_text(
            "gate\truns_in\tartefact_repo\tartefact_path\twritten_at_ref\tnote\treader_gets_it\n"
            "tools/check-a-thing.py\tprecut.sh\t-\tstdout\tthe run\tprints its verdict\t-\n"
            "tools/check-an-unrecorded-thing.py\tprecut.sh\t-\tstdout\tthe run\tprints its verdict\t-\n")
        vague = run({"GATE_ARTEFACT_PRECUT": str(d / "precut.sh"),
                     "GATE_ARTEFACT_REGISTRY": str(d / "registry3.tsv")})
        step_ok = (vague.returncode == 1 and "how a reader gets the verdict" in vague.stdout)
        print(("PASS" if step_ok else "FAIL") + f" a-stdout-gate-that-does-not-say-how-to-read-it-is-red={vague.returncode}")
        ok = ok and step_ok

    print("TEST_CHECK_GATE_ARTEFACTS_" + ("OK" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
