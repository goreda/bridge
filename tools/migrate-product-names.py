#!/usr/bin/env python3
"""Replace resolvable product names in a bridge document with stable references.

The class is resolution, computed by tools/product-name-class.py: a name counts if it resolves to a path in one of
the five product trees. This tool does the replacement, and the private key it writes distinguishes the two kinds
(main, 2026-12-28 12:39):

  reference  the name resolves to a product path and means it  -> keyed to that path
  collision  the name resolves to a product file only because the product tree carries a file of the same name,
             and the document does not mean that file           -> keyed as a collision resolving to nothing product-side

Uniform in public: both become the same shape, a reference and nothing else. Distinguished in private, because the
public surface's job is to stop resolving, not to explain.

WHAT THIS TOOL GOT WRONG ON ITS FIRST RUN, kept here because the next person will make the same move (2026-12-28
12:43): it replaced a name that was part of a COMMAND. `bash run.sh wrapper_checks=6 fail=0` became `bash ref-0003
wrapper_checks=6 fail=0`, which is a line that no longer says what was run. Uniform-in-public is the right rule for
what the surface RESOLVES to; it is the wrong rule for what the surface INSTRUCTS. A name inside a command, a code
span or a file that a tool executes is not a reference to be labelled, it is an instruction, and labelling it
corrupts the record. That distinction is not in this tool yet, which is why its first sweep was reverted rather than
kept: 64 occurrences are back on the surface and none of them is worth a corrupted command line.

THE RULE, FINAL FORM (main, 2026-12-28 12:50, after 1ns found the third version of the same failure): A RECORD
DESCRIBES A COMMAND THAT RAN; A GUIDE INSTRUCTS SOMEONE TO RUN ONE. In a record the parameters stay verbatim and the
identity becomes a reference, so the reader can reconstruct what happened. In a guide the filename IS the instruction:
a reader who cannot resolve it cannot execute the step, and a guide that cannot be executed is not a guide. So a
record's name becomes a reference, a guide's executable step keeps its filename, and a guide that needs one is not
public at all - it moves to the private i2i path, because a guide instructing someone to run a product file is in the
class Block 2536 took off this surface.

Usage: migrate-product-names.py --file DOC --key KEY.tsv [--kind collision|reference] [--dry-run]
       migrate-product-names.py --file DOC --key KEY.tsv --declare-kind NAME=kind,...
"""
import argparse, os, re, subprocess, sys

CANDIDATE = re.compile(r'(?<![\w./-])([A-Za-z0-9_][A-Za-z0-9_.+-]*\.[A-Za-z0-9]{1,6})(?![\w-])')
TREES = [('/home/sandbox/work/gorav', None), ('/home/sandbox/work/middots', None),
         ('/home/sandbox/work/middots-mailing', None), ('/home/sandbox/work/kni', None),
         ('/home/sandbox/work/instinct', 'archive/gor')]


def index():
    base = {}
    for repo, sub in TREES:
        cmd = ['git', '-C', repo, 'ls-files'] + ([sub] if sub else [])
        out = subprocess.run(cmd, capture_output=True, text=True).stdout
        for p in out.splitlines():
            base.setdefault(os.path.basename(p), p)
    return base


def _index_one(repo):
    out = subprocess.run(['git', '-C', repo, 'ls-files'], capture_output=True, text=True).stdout
    return {os.path.basename(p): p for p in out.splitlines()}


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--file', required=True)
    ap.add_argument('--key', required=True)
    ap.add_argument('--kind', default='reference', choices=['reference', 'collision'])
    ap.add_argument('--declare-kind', default='')
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--product-repo', default='', help='fixture product tree for the tests; default is the five we ship')
    a = ap.parse_args(argv[1:])
    idx = index() if not a.product_repo else _index_one(a.product_repo)
    kinds = dict(kv.split('=') for kv in a.declare_kind.split(',') if kv)
    lines = open(a.file, encoding='utf-8').read().split('\n')
    known = {}
    if os.path.exists(a.key):
        for row in open(a.key).read().split('\n'):
            if row and not row.startswith('#') and '\t' in row:
                ref, name = row.split('\t')[:2]
                known[name] = ref
    # A name in PROSE becomes a reference. A name inside a command or a code span becomes a reference in the house
    # form `[ref-NNNN]`, with its arguments, flags and numbers left exactly as they were (main, 2026-12-28 12:44):
    # the command must still be the command, minus the name. `bash ref-0003 wrapper_checks=6` was wrong because a
    # bare reference reads as an argument; `bash [ref-0003] wrapper_checks=6` still reads as the script that was run.
    CMDLINE = re.compile(r'(^|\s)(bash|sh|python3?|\./|\$ )')
    out, added, hits, in_fence = [], [], 0, False
    for l in lines:
        if l.lstrip().startswith('>'):      # the note is not content; it is the record of itself
            out.append(l)
            continue
        cmd_ctx = bool(CMDLINE.search(l)) or in_fence or l.count('`') % 2 == 1
        def repl(m):
            nonlocal hits
            tok = m.group(1)
            if tok not in idx:
                return tok
            hits += 1
            if tok not in known:
                ref = 'ref-%04d' % (len(known) + 1)
                known[tok] = ref
                kind = kinds.get(tok, a.kind)
                target = idx[tok] if kind == 'reference' else 'collision:nothing-product-side'
                added.append((ref, tok, kind, target))
            return ('[%s]' % known[tok]) if cmd_ctx else known[tok]
        out.append(CANDIDATE.sub(repl, l))
    text = '\n'.join(out)
    left = sum(1 for m in CANDIDATE.finditer(text) if m.group(1) in idx)
    print(f"MIGRATE {os.path.basename(a.file)} replaced={hits} new_refs={len(added)} remaining={left}")
    if a.dry_run:
        return 0
    open(a.file, 'w', encoding='utf-8').write(text)
    with open(a.key, 'a', encoding='utf-8') as fh:
        if os.path.getsize(a.key) == 0 if os.path.exists(a.key) else True:
            fh.write('# reference\tname\tkind\tresolves_to (private key: uniform in public, distinguished here)\n')
        for ref, tok, kind, target in added:
            fh.write(f"{ref}\t{tok}\t{kind}\t{target}\n")
    return 0 if left == 0 else 1


if __name__ == '__main__':
    sys.exit(main(sys.argv))
