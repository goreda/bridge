#!/usr/bin/env python3
"""Rule 47: the three forms the standing recipe requires, checked by print instead of by reading.

The desk has no toolchain, so it cannot prove a packet compiles. What it can prove is that the
three forms the recipe depends on hold:

  entry form     `-parse-as-library` forbids top-level expressions, so the test file must have
                 exactly one `@main` entry point and nothing after its last closing brace.
  signature      every call site's labels match the declaration it calls (rule 46).
  failable init  a type whose only initialiser is failable cannot be built with `Type()`.

Usage:
  tools/check-recipe-conformance.py SRC[,SRC2,...] TEST.swift [--verbose]

SRC is a .swift file or a directory (expanded to every *.swift in it, sorted). Functions are
derived from the sources themselves - every function declared there and called in the test -
so there is no function list to forget.

Prints exactly one verdict line: RECIPE_CONFORMANCE_OK, or one `MISMATCH <item>: <detail>`
line per failing item followed by RECIPE_CONFORMANCE_MISMATCH. `--verbose` adds `checked:`
lines that carry no verdict token. Exit 0 only on OK.
"""
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location('sig', os.path.join(HERE, 'check-signature-labels.py'))
sig = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sig)


def expand(given):
    paths = []
    for g in given.split(','):
        g = g.strip()
        if os.path.isdir(g):
            paths.extend(sorted(os.path.join(g, f) for f in os.listdir(g) if f.endswith('.swift')))
        elif g:
            paths.append(g)
    return paths


def entry_form(test_src):
    """Return a list of problems with the file's entry form."""
    problems = []
    mains = len(re.findall(r'(?m)^\s*@main\b', test_src))
    if mains != 1:
        problems.append('@main count is %d, the recipe needs exactly 1' % mains)
    # text after the last closing brace, comments and whitespace aside
    last = test_src.rfind('}')
    tail = test_src[last + 1:] if last >= 0 else ''
    tail = re.sub(r'//[^\n]*', '', tail)
    tail = re.sub(r'/\*.*?\*/', '', tail, flags=re.S).strip()
    if tail:
        line = test_src.count('\n', 0, last + 1) + 1
        problems.append('top-level expression after the last closing brace (from line %d): %r'
                        % (line, tail.splitlines()[0][:80]))
    return problems


def failable_types(srcs):
    """Type names declared in the sources that have a failable initialiser."""
    names = set()
    for path, text in srcs:
        for m in re.finditer(r'\b(?:struct|class|enum)\s+([A-Za-z_][A-Za-z0-9_]*)', text):
            names.add(m.group(1))
    failable = set()
    for path, text in srcs:
        for m in re.finditer(r'\binit\?\s*\(', text):
            # the nearest type declared above this init?
            best, best_end = None, -1
            for t in re.finditer(r'\b(?:struct|class|enum)\s+([A-Za-z_][A-Za-z0-9_]*)', text):
                if t.end() < m.start() and t.end() > best_end:
                    best, best_end = t.group(1), t.end()
            if best:
                failable.add(best)
    return failable


def zero_arg_constructs(test_src, names):
    """`Type()` call sites in the test for the given type names."""
    hits = []
    for name in names:
        for m in re.finditer(r'(?<![A-Za-z0-9_.])' + re.escape(name) + r'\(\s*\)', test_src):
            hits.append((name, test_src.count('\n', 0, m.start()) + 1))
    return hits


def main(argv):
    # An argument this gate does not understand is refused, never ignored. `--ref HEAD` was read as a cut
    # directory named HEAD and printed CUT_QUEUED_OK with cards=0, and a typo like `--change` for `--changed`
    # would run the whole-tree mode in silence. A gate that reports success about an argument it never
    # understood is worse than one that fails, because the green is the thing people act on (main, 2026-12-23 13:06).
    _known = {'--verbose'}
    _unknown = [a for a in argv[1:] if a.startswith("--") and a.split("=")[0] not in _known]
    if _unknown:
        print("BAD_ARG %s: this gate does not understand %s, so it did not run"
              % (__file__.rsplit("/", 1)[-1], ", ".join(_unknown)))
        sys.exit(2)
    args = [a for a in argv[1:] if not a.startswith('--')]
    verbose = '--verbose' in argv
    if len(args) < 2:
        # 2026-12-25 (main): this printed the docstring and nothing else, so a run that could not start looked
        # like a page of prose rather than a refusal. The verdict comes first, in the shape
        # PUBLIC_COORDINATES_NOT_RUN and VERDICT_TARGETS_NO_INPUT already use: it names what is missing, and the
        # exit code is non-zero.
        missing = ' and '.join(m for m, have in (('<source files>', len(args) >= 1), ('<test file>', len(args) >= 2))
                               if not have)
        print('RECIPE_CONFORMANCE_NOT_RUN missing %s, so this gate did not run' % missing)
        print(__doc__)
        return 2
    src_paths, test_path = expand(args[0]), args[1]
    srcs = [(p, sig.strip_noise(open(p).read())) for p in src_paths]
    test = sig.strip_noise(open(test_path).read())
    mismatches, checked, skipped = [], [], []

    problems = entry_form(test)
    if problems:
        for p in problems:
            mismatches.append('entry form: ' + p)
    else:
        checked.append('entry form: exactly one @main, nothing after the last closing brace')

    # An identifier that is both a function and an enum case with an associated value cannot be
    # told apart by name, so it is reported and skipped rather than guessed at in either direction.
    case_names = set()
    for path, text in srcs:
        for m in re.finditer(r'\bcase\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(', text):
            case_names.add(m.group(1))

    funcs = []
    for path, text in srcs:
        for m in re.finditer(r'\bfunc\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?:<[^>]*>)?\s*\(', text):
            name = m.group(1)
            if name in ('main', 'check') or name in funcs:
                continue
            if not sig.call_sites(test, name):
                continue
            if name in case_names:
                line = ('signature %s: skipped, the name is also an enum case in the sources' % name)
                if line not in skipped:
                    skipped.append(line)
                continue
            funcs.append(name)
    for func in funcs:
        decl, where = None, None
        for path, text in srcs:
            decl = sig.declaration(text, func)
            if decl is not None:
                where = path
                break
        if decl is None:
            mismatches.append('signature %s: declaration not found in the files given (%s)'
                              % (func, ', '.join(src_paths)))
            continue
        sites = sig.call_sites(test, func)
        bad = [(line, labels) for line, labels in sites if not sig.labels_match(decl, labels)]
        if bad:
            for line, labels in bad:
                mismatches.append('signature %s: line %d passes %s, declared %s'
                                  % (func, line, ' | '.join(labels), ' | '.join(decl)))
        else:
            checked.append('signature %s: %d call sites match %s' % (func, len(sites), ' | '.join(decl)))

    fail = failable_types(srcs)
    hits = zero_arg_constructs(test, fail)
    if hits:
        for name, line in hits:
            mismatches.append('failable init: line %d builds %s() but its only initialiser is failable'
                              % (line, name))
    else:
        checked.append('failable init: no zero-argument construction of %s'
                       % (', '.join(sorted(fail)) if fail else '(no failable-init types in the sources)'))

    if verbose:
        for line in checked:
            print('checked: ' + line)
        for line in skipped:
            print('skipped: ' + line)
    for line in mismatches:
        print('MISMATCH ' + line)
    print('RECIPE_CONFORMANCE_MISMATCH' if mismatches else 'RECIPE_CONFORMANCE_OK')
    return 1 if mismatches else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
