#!/usr/bin/env python3
"""check-vendor-manifest: the vendored manifest's claims have to hold against the tree it ships with.

The vendored Package.swift is hand-edited on purpose. It is the upstream manifest with local
decisions applied, and those decisions are not derivable: shader-twin-tests keeps seven excludes of
which five name paths that are not in the tree, four targets have their upstream excludes dropped
entirely, subtitle-controller-tests deliberately does not compile five files that sit in its
directory, and ClockScenarioReplay.swift is in the manifest without being in the pin's added_files.
Measured 2026-12-14: no generator reproduces that file byte for byte, so "the produced file equals
today's file" is a test that cannot be written.

What can be checked is what a wrong hand edit breaks. Four invariants, each one a way a target
quietly stops being what it says it is:

  M1  every target's path is a directory in the tree. A target whose path is not there is not
      built, and a manifest edit that renames or moves a directory leaves the target behind.
  M2  every product names a target that exists. A product pointing at a deleted or renamed target
      is how a public library disappears from the package while the manifest still advertises it.
  M3  every file in the pin's added_files is compiled by the target that owns its directory:
      that directory has a target, the file is not excluded, and it is inside the target's
      sources list when the target declares one. This is the FrameCadence case - the one file the
      pin adds on purpose, and the one a manifest edit can silently drop.
  M4  no exclude escapes its target's directory. An exclude of "../Something" or an absolute path
      removes files outside the target it belongs to, which is a hand edit that looks local and is
      not.

Exit 0 only when every invariant holds. One line per invariant with its count, then one line per
failure. The counts are the point as much as the verdict: an invariant that passes because it
found nothing to look at is not passing.
"""
from __future__ import annotations

import argparse
import json
import posixpath
import re
import sys
from pathlib import Path

CALL = re.compile(r"\.(library|executable|executableTarget|testTarget|target|systemLibrary|binaryTarget|plugin|macro)\s*\(")
TARGET_KINDS = {"executableTarget", "testTarget", "target", "systemLibrary", "binaryTarget", "macro"}
PRODUCT_KINDS = {"library", "executable", "plugin"}
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')


def strip_comments(text: str) -> str:
    out, i, n, in_str = [], 0, len(text), False
    while i < n:
        ch = text[i]
        if in_str:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(text[i + 1])
                i += 2
                continue
            if ch == '"':
                in_str = False
            i += 1
            continue
        if ch == '"':
            in_str = True
            out.append(ch)
            i += 1
            continue
        if text.startswith("//", i):
            while i < n and text[i] != "\n":
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def block(text: str, open_idx: int) -> str:
    depth, i, n, in_str = 0, open_idx, len(text), False
    while i < n:
        ch = text[i]
        if in_str:
            if ch == "\\":
                i += 2
                continue
            if ch == '"':
                in_str = False
        elif ch == '"':
            in_str = True
        elif ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
            if depth == 0:
                return text[open_idx + 1 : i]
        i += 1
    raise ValueError("unbalanced call block")


def split_args(body: str) -> list[str]:
    args, depth, i, n, in_str, cur = [], 0, 0, len(body), False, []
    while i < n:
        ch = body[i]
        if in_str:
            cur.append(ch)
            if ch == "\\" and i + 1 < n:
                cur.append(body[i + 1])
                i += 2
                continue
            if ch == '"':
                in_str = False
            i += 1
            continue
        if ch == '"':
            in_str = True
            cur.append(ch)
        elif ch in "([{":
            depth += 1
            cur.append(ch)
        elif ch in ")]}":
            depth -= 1
            cur.append(ch)
        elif ch == "," and depth == 0:
            args.append("".join(cur).strip())
            cur = []
        else:
            cur.append(ch)
        i += 1
    if "".join(cur).strip():
        args.append("".join(cur).strip())
    return args


def args_of(body: str) -> dict[str, str]:
    out = {}
    for a in split_args(body):
        m = re.match(r"^(\w+)\s*:\s*(.*)$", a, re.S)
        if m:
            out[m.group(1)] = m.group(2).strip()
        elif a.startswith("."):
            out.setdefault("_dependencies", a)
    return out


def strings(value: str) -> list[str]:
    return STRING.findall(value)


def read_manifest(package: Path) -> tuple[list[dict], list[dict]]:
    text = strip_comments(package.read_text(encoding="utf-8"))
    targets, products = [], []
    for m in CALL.finditer(text):
        kind, body = m.group(1), args_of(block(text, m.end() - 1))
        if kind in TARGET_KINDS:
            name = strings(body.get("name", ""))
            if not name:
                continue
            sources = body.get("sources")
            targets.append(
                {
                    "kind": kind,
                    "name": name[0],
                    "path": (strings(body["path"])[0] if "path" in body else None),
                    "exclude": strings(body.get("exclude", "")),
                    "sources": strings(sources) if sources is not None else None,
                }
            )
        elif kind in PRODUCT_KINDS:
            products.append({"kind": kind, "name": (strings(body.get("name", "")) or ["?"])[0], "targets": strings(body.get("targets", ""))})
    return targets, products


def default_path(target: dict) -> str:
    if target["path"]:
        return target["path"]
    base = "Tests" if target["kind"] == "testTarget" else "Sources"
    return f"{base}/{target['name']}"


def check(tree: Path, targets: list[dict], products: list[dict], added: dict[str, str]) -> list[str]:
    fails: list[str] = []
    counts = {"M1": len(targets), "M2": 0, "M3": len(added), "M4": 0}

    for t in targets:
        p = default_path(t)
        if not (tree / p).is_dir():
            fails.append(f"M1 {t['name']}: path {p} is not a directory in the tree")

    names = {t["name"] for t in targets}
    for prod in products:
        counts["M2"] += len(prod["targets"])
        for ref in prod["targets"]:
            if ref not in names:
                fails.append(f"M2 {prod['kind']} {prod['name']}: names target {ref}, which is not declared")

    owners = sorted(((default_path(t), t) for t in targets), key=lambda pair: len(pair[0]), reverse=True)
    for rel in sorted(added):
        rel_n = posixpath.normpath(rel)
        owner = next(((p, t) for p, t in owners if rel_n.startswith(p + "/")), None)
        if owner is None:
            fails.append(f"M3 {rel}: no target owns this directory")
            continue
        p, t = owner
        inner = rel_n[len(p) + 1 :]
        for ex in t["exclude"]:
            ex_n = posixpath.normpath(ex)
            if inner == ex_n or inner.startswith(ex_n + "/"):
                fails.append(f"M3 {rel}: excluded by target {t['name']} (exclude {ex})")
                break
        else:
            if t["sources"] is not None and not any(inner == s or inner.startswith(posixpath.normpath(s) + "/") for s in t["sources"]):
                fails.append(f"M3 {rel}: target {t['name']} declares sources {t['sources']}, which do not reach this file")

    for t in targets:
        p = default_path(t)
        for ex in t["exclude"]:
            counts["M4"] += 1
            if ex.startswith("/"):
                fails.append(f"M4 {t['name']}: exclude {ex} is absolute")
                continue
            joined = posixpath.normpath(posixpath.join(p, ex))
            if joined == ".." or joined.startswith("../") or not joined.startswith(p):
                fails.append(f"M4 {t['name']}: exclude {ex} escapes {p} (resolves to {joined})")

    return [f"M1 targets={counts['M1']} M2 products={len(products)} target_refs={counts['M2']} "
            f"M3 added_files={counts['M3']} M4 excludes={counts['M4']}"] + fails


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--package", default="archive/gor/Packages/gorav/Package.swift")
    ap.add_argument("--pin", default="archive/gor/gorav-197d-pin.json")
    ap.add_argument("--tree", default=None, help="tree root the manifest's paths are relative to (default: the package's directory)")
    a = ap.parse_args()

    package, pin = Path(a.package), Path(a.pin)
    for f in (package, pin):
        if not f.is_file():
            print(f"FAIL {f}: missing")
            return 1
    tree = Path(a.tree) if a.tree else package.parent
    targets, products = read_manifest(package)
    added = json.loads(pin.read_text(encoding="utf-8")).get("added_files") or {}
    if not isinstance(added, dict):
        print("FAIL pin added_files: expected a path -> digest object")
        return 1
    if not targets:
        print("FAIL manifest: no targets parsed, which is not a pass")
        return 1

    lines = check(tree, targets, products, added)
    print(lines[0])
    for line in lines[1:]:
        print(line)
    return 0 if len(lines) == 1 else 1


if __name__ == "__main__":
    sys.exit(main())
