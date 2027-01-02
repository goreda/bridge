#!/usr/bin/env python3
"""Classify a name the compiler reported as `cannot find 'X' in scope`.

Three outcomes, three names, because they are three different repairs:

  never-existed           no definition anywhere in the tree, and nothing else in the tree mentions
                          the name: the test invented it.
  exists-not-reachable    a definition exists in Sources/<T>, but <T> is not a dependency of the
                          target under test: the type is there, the import is what is missing.
  moved-or-removed        no definition, but other files in the tree still mention the name: it was
                          somewhere once, or it lives outside this tree now.

Read-only. It never decides a verdict; it only names why a name is missing, so a gate can print
"test target depends on something that does not exist" instead of "test red" (owner card, 2027-01-03).

Why the third outcome is not the first: a name nobody ever wrote appears exactly once, in the file
that fails; a name that moved appears in the places that still expect it. Counting references is the
cheapest measurement that separates them without git history, which this host does not have.
"""
import os
import re
from pathlib import Path

DEF_RE = re.compile(r"^\s*(?:@\w+\s+)*(?:public |internal |private |fileprivate |open |final )*"
                    r"(?:enum|struct|class|protocol|typealias|actor)\s+%s\b")
SKIP_DIRS = {".build", ".git", "node_modules", "__pycache__"}


def _swift_files(root):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for f in filenames:
            if f.endswith(".swift"):
                yield Path(dirpath) / f


def _target_of(path, tree):
    """Sources/<target>/... -> <target>; Tests/<target>/... -> <target>."""
    try:
        rel = path.relative_to(tree)
    except ValueError:
        return ""
    parts = rel.parts
    if len(parts) >= 2 and parts[0] in ("Sources", "Tests"):
        return parts[1]
    return ""


def _deps_of(tree, target):
    """The dependency names Package.swift lists for `target`, best effort (no Swift manifest parser)."""
    pkg = Path(tree) / "Package.swift"
    if not pkg.is_file() or not target:
        return set()
    text = pkg.read_text(errors="replace")
    # .testTarget(name: "x", dependencies: ["a", "b"]) / .target(name: "x", dependencies: [...])
    pat = re.compile(r"\.(?:testTarget|target|executableTarget)\(\s*name:\s*\"%s\"(.*?)\)\s*,?\s*\n" % re.escape(target), re.S)
    m = pat.search(text)
    if not m:
        return set()
    body = m.group(1)
    dm = re.search(r"dependencies:\s*\[(.*?)\]", body, re.S)
    if not dm:
        return set()
    return set(re.findall(r"\"([^\"]+)\"", dm.group(1)))


def classify_missing(tree, name, target="", exclude_file=""):
    """Return (class, detail). `target` is the target under test, when known."""
    tree = Path(tree)
    sources = tree / "Sources"
    definition_in = None
    if sources.is_dir():
        pat = re.compile(DEF_RE.pattern % re.escape(name))
        for f in _swift_files(sources):
            try:
                for line in f.read_text(errors="replace").splitlines():
                    if pat.match(line):
                        definition_in = f
                        break
            except OSError:
                continue
            if definition_in:
                break
    if definition_in is not None:
        owner = _target_of(definition_in, tree)
        deps = _deps_of(tree, target) if target else set()
        rel = definition_in.relative_to(tree)
        if target and owner and owner not in deps and owner != target:
            return "exists-not-reachable", "defined in %s (target %s), which %s does not depend on" % (rel, owner, target or "the target under test")
        # Defined and reachable by the manifest: the file-level typecheck still could not see it.
        return "exists-not-reachable", "defined in %s (target %s), not visible to this file-level typecheck" % (rel, owner or "?")

    # No definition: does anything else in the tree still mention the name?
    # The failing file itself always mentions the name; counting it would make every missing name
    # look "moved". Only OTHER files count as evidence that the name once existed.
    _excl = str(Path(exclude_file).resolve()) if exclude_file else ""
    mentions = []
    for base in (sources, tree / "Tests"):
        if not base.is_dir():
            continue
        for f in _swift_files(base):
            if _excl and str(f.resolve()) == _excl:
                continue
            try:
                if name in f.read_text(errors="replace"):
                    mentions.append(f)
                    if len(mentions) > 3:
                        break
            except OSError:
                continue
        if len(mentions) > 3:
            break
    if mentions:
        return "moved-or-removed", "no definition, still mentioned in %s" % ", ".join(str(m.relative_to(tree)) for m in mentions[:3])
    return "never-existed", "no definition and no other mention anywhere in the tree"
