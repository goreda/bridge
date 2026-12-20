"""Resolve a product source unit to the file that carries it now.

One lookup, no second algorithm. In order:

  1. the indexed path itself, when it is a file;
  2. the file that carries the same name anywhere under the row's own top-level
     tree - a unit that moved between station directories, which census.py:62
     already does and says out loud ("station-moved parts resolve by name, not by
     pinned station dir"). One hit resolves as moved. Two or more is an ambiguity
     and refuses, because picking one of them is how a reader ends up measuring
     the wrong file. Every regular file is indexed, not only *.swift: a fixture,
     a yaml or a python file moves the same way;
  3. the retirement ledger, matched by identity rather than by path equality - the
     row's path, a carrier the record names, or the same unit under an older
     station directory. The record is returned with the carrier so a caller never
     has to look it up again by the row's path;
  4. nothing left: a hole. Raise HoleError.

A name that resolves to nothing is never returned as None: a reader that silently
reads nothing is how a retired path stayed in the index for a whole epoch while
its harness reported a crash.

Both readers are lazy: importing this module needs no tree.
"""
import importlib.util
import json
import pathlib

LEDGER = 'Tests/Structure/retirements.json'
SECTION_SOURCE = 'Tests/Structure/section_source.py'


class HoleError(LookupError):
    """The unit is not in the tree, is not a MARK section, and is not in the ledger."""


class AmbiguousError(HoleError):
    """More than one file carries the name: refuse rather than pick one."""


class MissingCarrier(HoleError):
    """The ledger knows the unit, but the carrier it names is not in the tree."""


def _ledger(root):
    """Three ways to find a record: by its own path, by a carrier it names, by basename."""
    path = pathlib.Path(root) / LEDGER
    if not path.is_file():
        return {}, {}, {}
    entries = json.loads(path.read_text())['entries']
    by_path = {}
    by_name = {}
    by_carrier = {}
    for e in entries:
        by_path[e['path']] = e
        by_name.setdefault(e['path'].rsplit('/', 1)[-1], []).append(e)
        for carrier in (e.get('replacements') or {}):
            by_carrier.setdefault(carrier.split('#')[0], []).append(e)
    return by_path, by_name, by_carrier


def _section_source(root):
    path = pathlib.Path(root) / SECTION_SOURCE
    if not path.is_file():
        return None
    spec = importlib.util.spec_from_file_location('section_source', path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def name_index(root, scope='Sources'):
    """basename -> sorted files under one top-level tree. Built once, not once per row.

    The scope is the row's own first path segment, so a file that moved inside Sources or
    inside Packages resolves, while a Packages row never binds to a Sources file that
    happens to share a basename (main.swift is everywhere).
    """
    out = {}
    base = pathlib.Path(root) / scope
    if not base.is_dir():
        return out
    for p in base.rglob('*'):
        if p.is_file() and not p.is_symlink() and '__pycache__' not in p.parts:
            out.setdefault(p.name, []).append(p)
    return {k: sorted(v) for k, v in out.items()}


def _carrier(root, path, entry):
    pins = entry.get('replacements') or {}
    for carrier in sorted(pins):
        candidate = pathlib.Path(root) / carrier.split('#')[0]
        if candidate.is_file():
            return candidate
    raise MissingCarrier('retired record %s (matched by %s) names no carrier present in the tree: %s'
                         % (entry.get('path'), path, ', '.join(sorted(pins)) or '(none recorded)'))


def _ledger_entry(path, by_path, by_name, by_carrier):
    """Identity, not path equality: a row can be a record's own path, a carrier the record
    names, or the same unit under an older station directory."""
    entry = by_path.get(path)
    if entry is not None:
        return entry
    recs = by_carrier.get(path) or []
    if len(recs) == 1:
        return recs[0]
    # A basename can only stand in for a path inside Sources/gor: the ledger records
    # nothing else, and a Packages row named main.swift must never bind to it.
    if not path.startswith('Sources/gor/'):
        return None
    cand = by_name.get(path.rsplit('/', 1)[-1], [])
    return cand[0] if len(cand) == 1 else None


def resolve_indexed(root, path, index=None):
    """Resolve an indexed path. Returns (Path, 'kept'|'moved'|'retired', record or None)."""
    root = pathlib.Path(root)
    if (root / path).is_file():
        return root / path, 'kept', None
    idx = index if index is not None else name_index(root, path.split('/', 1)[0])
    name = pathlib.Path(path).name
    hits = idx.get(name, [])
    if len(hits) == 1:
        return hits[0], 'moved', None
    if len(hits) > 1:
        raise AmbiguousError('ambiguous unit %s: %d files carry that name (%s)'
                             % (name, len(hits),
                                ', '.join(h.relative_to(root).as_posix() for h in hits[:6])))
    by_path, by_name, by_carrier = _ledger(root)
    entry = _ledger_entry(path, by_path, by_name, by_carrier)
    if entry is None:
        raise HoleError('no file at %s, no file of that name, and no ledger record' % path)
    return _carrier(root, path, entry), 'retired', entry


def resolve(root, name, index=None):
    """Return the Path of the file that carries unit `name`."""
    root = pathlib.Path(root)
    name = pathlib.Path(name).name
    idx = index if index is not None else name_index(root, 'Sources')
    hits = idx.get(name, [])
    if len(hits) == 1:
        return hits[0]
    if len(hits) > 1:
        raise AmbiguousError('ambiguous unit %s: %d files carry that name (%s)'
                             % (name, len(hits),
                                ', '.join(h.relative_to(root).as_posix() for h in hits[:6])))
    mod = _section_source(root)
    if mod is not None:
        try:
            return pathlib.Path(mod.section_file(root, name))
        except (KeyError, ValueError, FileNotFoundError, AssertionError):
            pass
    by_path, by_name, by_carrier = _ledger(root)
    entry = _ledger_entry('Sources/gor/' + name, by_path, by_name, by_carrier)
    if entry is not None:
        return _carrier(root, 'Sources/gor/' + name, entry)
    raise HoleError('no file, no MARK section and no ledger record for %s' % name)


def resolve_retired(root, retired_path):
    """Resolve a path that policy.tsv or a harness still names after its retirement."""
    root = pathlib.Path(root)
    by_path, by_name, by_carrier = _ledger(root)
    entry = _ledger_entry(retired_path, by_path, by_name, by_carrier)
    if entry is None:
        return resolve(root, pathlib.Path(retired_path).name)
    return _carrier(root, retired_path, entry)
