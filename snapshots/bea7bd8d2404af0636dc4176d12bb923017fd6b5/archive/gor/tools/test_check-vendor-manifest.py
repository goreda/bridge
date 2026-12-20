#!/usr/bin/env python3
"""Four invariants, each shown failing on a mutation and holding on the real tree.

check-vendor-manifest.py exists because the manifest cannot be generated: measured 2026-12-14, the
local Package.swift carries decisions no rule reproduces (five of shader-twin-tests' seven excludes
name paths that are not in the tree, four targets have upstream excludes dropped, subtitle-controller-
tests deliberately skips five files in its own directory, ClockScenarioReplay.swift is in the manifest
without being in the pin's added_files). So the tool checks properties instead of comparing files.

That makes the test's job the hard one: a checker that returns 0 on everything is indistinguishable
from a checker that works, and "it passed before the fix" is not a passing test. Every case below
runs the tool twice - once on a control that must pass, once on the same tree with one thing broken -
and asserts the exit code and the message that names the broken thing.

The real-tree case runs last, on archive/gor/Packages/gorav/Package.swift, and then breaks the one
file the pin adds on purpose to prove the green run was a measurement and not a mood.

Usage: python3 test_check-vendor-manifest.py [path-to-check-vendor-manifest.py]
"""
import hashlib
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
TOOL = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else HERE / "check-vendor-manifest.py"

MANIFEST = """// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Fixture",
    products: [.library(name: "Core", targets: ["Core"]), .executable(name: "core-tests", targets: ["core-tests"])],
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        // .target(name: "Ghost", path: "Sources/Ghost"),
        .executableTarget(name: "core-tests",
                dependencies: ["Core"],
                path: "Sources/core-tests",
                exclude: ["run.sh", "fixtures"],
                sources: ["Main.swift"]),
        .executableTarget(name: "shader-twin-tests", path: "Sources/shader-twin-tests", exclude: ["fixtures", "msl", "README.md"])
    ]
)
"""

TREE = {
    "Sources/Core/Core.swift": "// core\n",
    "Sources/core-tests/Main.swift": "// main\n",
    "Sources/core-tests/run.sh": "#!/bin/sh\n",
    "Sources/core-tests/fixtures/a.txt": "a\n",
    "Sources/shader-twin-tests/twin.swift": "// twin\n",
}

ADDED = {"Sources/Core/Core.swift": "unused-digest-the-checker-never-reads"}

rows = []


def build(root: Path, manifest: str = MANIFEST, added: dict = ADDED, tree: dict = TREE) -> tuple[Path, Path]:
    tree_root = root / "tree"
    for rel, body in tree.items():
        p = tree_root / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(body, encoding="utf-8")
    package = tree_root / "Package.swift"
    package.write_text(manifest, encoding="utf-8")
    pin = root / "pin.json"
    pin.write_text('{"added_files": ' + __import__("json").dumps(added) + "}", encoding="utf-8")
    return package, pin


def run(package: Path, pin: Path, tree: Path | None = None) -> tuple[int, str]:
    cmd = [sys.executable, str(TOOL), "--package", str(package), "--pin", str(pin)]
    if tree is not None:
        cmd += ["--tree", str(tree)]
    p = subprocess.run(cmd, capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr).strip()


def case(name: str, want_rc: int, want: str, manifest: str = MANIFEST, added: dict = ADDED, tree: dict = TREE) -> None:
    root = Path(tempfile.mkdtemp())
    try:
        package, pin = build(root, manifest, added, tree)
        rc, out = run(package, pin, root / "tree")
        ok = rc == want_rc and want in out
        rows.append((ok, name, rc, out.replace("\n", " | ")[:240]))
    finally:
        shutil.rmtree(root, ignore_errors=True)


def main() -> int:
    case("control: the fixture manifest holds all four", 0, "M1 targets=3 M2 products=2 target_refs=2 M3 added_files=1 M4 excludes=5")
    case("M1 a target's path is not in the tree", 1, "M1 Core: path Sources/Core2 is not a directory",
         manifest=MANIFEST.replace('name: "Core", path: "Sources/Core"', 'name: "Core", path: "Sources/Core2"'))
    case("M2 a product names a target that is not declared", 1, "M2 library Core: names target Cores",
         manifest=MANIFEST.replace('targets: ["Core"]', 'targets: ["Cores"]'))
    case("M3 an added file is excluded by its owner", 1, "M3 Sources/Core/Core.swift: excluded by target Core (exclude Core.swift)",
         manifest=MANIFEST.replace('name: "Core", path: "Sources/Core"', 'name: "Core", path: "Sources/Core", exclude: ["Core.swift"]'))
    case("M3 an added file is outside its owner's sources list", 1, "which do not reach this file",
         manifest=MANIFEST.replace('name: "Core", path: "Sources/Core"', 'name: "Core", path: "Sources/Core", sources: ["Other.swift"]'))
    case("M3 an added file has no owning target", 1, "M3 Sources/Nowhere/x.swift: no target owns this directory",
         added={"Sources/Nowhere/x.swift": "d"})
    case("M4 an exclude escapes its target directory", 1, "M4 core-tests: exclude ../Core escapes Sources/core-tests",
         manifest=MANIFEST.replace('exclude: ["run.sh", "fixtures"]', 'exclude: ["run.sh", "../Core"]'))
    case("M4 an exclude is absolute", 1, "M4 core-tests: exclude /tmp/x is absolute",
         manifest=MANIFEST.replace('exclude: ["run.sh", "fixtures"]', 'exclude: ["run.sh", "/tmp/x"]'))
    case("a commented-out target is not a target", 0, "M1 targets=4",
         manifest=MANIFEST.replace('// .target(name: "Ghost"', '.target(name: "Ghost2", path: "Sources/Core") // '))

    real = REPO / "archive/gor/Packages/gorav/Package.swift"
    pin = REPO / "archive/gor/gorav-197d-pin.json"
    if real.is_file() and pin.is_file():
        rc, out = run(real, pin)
        rows.append((rc == 0 and "M1 targets=" in out, "real tree: the vendored manifest holds", rc, out.replace("\n", " | ")[:240]))
        root = Path(tempfile.mkdtemp())
        try:
            text = real.read_text(encoding="utf-8")
            anchor = '"FrameCadence.swift", '
            n = text.count(anchor)
            if n != 1:
                rows.append((False, "real tree mutation: anchor occurs once", 0, f"anchor count {n}, so the mutation below proves nothing"))
            mutated = text.replace(anchor, "")
            package = root / "Package.swift"
            package.write_text(mutated, encoding="utf-8")
            rc, out = run(package, pin, real.parent)
            want = "M3 Sources/GorAVMetalPresenter/core/FrameCadence.swift: target GorAVMetalPresenter declares sources"
            rows.append((rc == 1 and want in out, "real tree mutation: dropping the pin's added file from its sources list is caught", rc, out.replace("\n", " | ")[:240]))
        finally:
            shutil.rmtree(root, ignore_errors=True)
    else:
        rows.append((False, "real tree: present", 0, "archive/gor/Packages/gorav/Package.swift or the pin is missing, so the real-tree case did not run"))

    bad = 0
    for ok, name, rc, out in rows:
        print(f"{'PASS' if ok else 'FAIL'}  {name}  rc={rc}  {out}")
        bad += 0 if ok else 1
    print(f"{len(rows) - bad}/{len(rows)} passed")
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
