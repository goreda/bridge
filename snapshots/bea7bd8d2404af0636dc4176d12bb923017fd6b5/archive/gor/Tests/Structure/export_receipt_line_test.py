#!/usr/bin/env python3
"""Guard: the run prints the identity of what made its file.

The 2026-12-19 failure mode was a receipt field that existed and was never printed: the numbers were
there, the run said nothing. This pins the print, not the storage.

Exit 0 = every property holds; exit 1 = at least one violation, printed by name.

    export_receipt_line_test.py              check the tree
    export_receipt_line_test.py --root DIR   check a copy of the tree
    export_receipt_line_test.py --self-test  each MUTATION must turn this guard red

MUTATIONS is plain data and `--self-test` is its consumer: the guard-check gate asks every guard for
one or the other, and a guard whose mutations nothing runs is a guard nobody has seen go red.
"""
import argparse
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# guard-red-rule-test reads this as data: each edit must turn this guard RED.
MUTATIONS = [
    {"why": "the receipt row stops being printed",
     "file": "Sources/gor/Export/UI.swift",
     "find": '        if let line = ExportReceiptLines.provider() { diagRow("receipt", line) }', "replace": ""},
    {"why": "the stored receipt line grows a second format of its own",
     "file": "Sources/gor/Export/Job.swift",
     "find": "public var providerLine: String? { provider?.receiptLine }",
     "replace": 'public var providerLine: String? { provider.map { "ffmpeg \\($0.ffmpegVersion)" } }'},
    {"why": "the encoder set stops being derived from the avcodec configuration",
     "file": "Sources/gor/Export/Encoding.swift",
     "find": 'let has264 = avcodecConfiguration.contains("--enable-libx264"), has265 = avcodecConfiguration.contains("--enable-libx265")',
     "replace": 'let has264 = true, has265 = true'},
    {"why": "the receipt line stops carrying x265's own build info",
     "file": "Sources/gor/Export/Encoding.swift",
     "find": '| x265 \\(x265Version) \\(x265BuildInfo) |',
     "replace": '| x265 \\(x265Version) |'},
]


def check_tree(root):
    """Every property, as a list of violations. Empty list = green."""
    failures = []
    enc_p = root / "Sources" / "gor" / "Export" / "Encoding.swift"
    ui_p = root / "Sources" / "gor" / "Export" / "UI.swift"
    job_p = root / "Sources" / "gor" / "Export" / "Job.swift"

    def check(name, ok, detail=""):
        if not ok:
            failures.append(name + ((": " + detail) if detail else ""))

    for p in (enc_p, ui_p, job_p):
        if not p.is_file():
            failures.append("missing file: " + p.name)
    if failures:
        return failures

    enc = enc_p.read_text(errors="replace")
    ui = ui_p.read_text(errors="replace")
    job = job_p.read_text(errors="replace")
    check("A: one place builds the provider line", "public enum ExportReceiptLines" in enc)
    check("A: it is guarded by the provider module",
          "#if canImport(gorencode)" in enc.split("public enum ExportReceiptLines")[1][:400])
    check("B: the line carries ffmpeg, x265 with its build info, x264 and the licence",
          "x265 \\(x265Version) \\(x265BuildInfo)" in enc and "x264 build \\(x264Build)" in enc
          and "licence \\(license)" in enc)
    check("B: the encoder set is derived from the avcodec configuration",
          'avcodecConfiguration.contains("--enable-libx265")' in enc)
    check("B: the stored receipt line is the same builder, not a second format",
          "public var providerLine: String? { provider?.receiptLine }" in job)
    check("C: the run prints it as a receipt row", 'diagRow("receipt", line)' in ui)
    return failures


def self_test():
    """Copy the three files into a scratch tree, apply each mutation, and require a red."""
    files = ["Sources/gor/Export/Encoding.swift", "Sources/gor/Export/UI.swift",
             "Sources/gor/Export/Job.swift"]
    caught = 0
    for m in MUTATIONS:
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            for rel in files:
                dst = tmp / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(ROOT / rel, dst)
            target = tmp / m["file"]
            text = target.read_text()
            if m["find"] not in text:
                print("SELFTEST_FAIL mutation does not apply: " + m["why"])
                continue
            target.write_text(text.replace(m["find"], m["replace"], 1))
            if check_tree(tmp):
                caught += 1
            else:
                print("SELFTEST_FAIL stayed green on: " + m["why"])
    if caught != len(MUTATIONS):
        print("SELFTEST_RED caught=%d of %d" % (caught, len(MUTATIONS)))
        return 1
    print("SELFTEST_OK mutations=%d caught=%d" % (len(MUTATIONS), caught))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=None)
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    if a.self_test:
        return self_test()
    failures = check_tree(Path(a.root).resolve() if a.root else ROOT)
    if failures:
        for f in failures:
            print("VIOLATION " + f)
        return 1
    print("EXPORT RECEIPT LINE GUARD ok: identity built once and printed per run")
    return 0


if __name__ == "__main__":
    sys.exit(main())
