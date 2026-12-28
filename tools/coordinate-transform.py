#!/usr/bin/env python3
"""Replace resolvable product COORDINATES in a bridge document with stable references.

THE RULE (main, 2026-12-28 15:01, the intersection of two failed versions of it):

    A TOKEN IS A COORDINATE only if it has a coordinate SHAPE *and* it RESOLVES TO EXACTLY ONE path.

    shape   (a) it contains a path separator `/`, or (b) it ends with an extension
    resolve exactly one path in the product trees; zero is does-not-resolve, more than one is ambiguous

Why both halves are needed, each learned by breaking the other:

  shape alone (the day's first pass)     substituted `SubtitleAutoLoad.patched.swift`, a file that exists nowhere,
                                         and `packets/198z/...`, a glob. A substitution that resolves to nothing
                                         leaves a coordinate that looks migrated and points at nothing.
  resolution alone (the corpus, 15:00)   substituted English words. The product trees carry directories named
                                         plan, tests, evidence, source, tools, service, delivery and out, so
                                         "resolves in a tree" turned prose into references - twenty cases of it,
                                         caught by the corpus on its first run and by nothing else.

An ambiguous token is a RECORD, not a decision (main, 2026-12-28 15:01): if a file name does not resolve to one
path we do not know which one the document meant, and we do not substitute what we do not know.

THE TOKEN IS MAXIMAL (main, 2026-12-28 14:58): the whole path from the earliest boundary to the extension or to
`:line`. `main.swift` alone is not the token when the document says `live-control-tests/main.swift`; substituting
the basename leaves the neighbour segment behind and produces a coordinate that resolves to the wrong file.

WHAT A SUBSTITUTION LOOKS LIKE (the house form, tools/migrate-product-names.py): prose becomes `ref-NNNN`, a
command or code span becomes `[ref-NNNN]` so it still reads as the thing that was run. A `:line` suffix is a
parameter of the record and stays verbatim: `ref-0007:136-140`. The private key carries ref -> token -> resolved
path, so the chain survives the token's removal from the public surface.

THE CLASS IS PRINTED, NOT ASSUMED: one line per run,
    resolved=N substituted=N untouched=N reason=not-a-coordinate:N,does-not-resolve:N,ambiguous:N
and every substitution is traceable to a resolution because the key row carries the path it resolved to.

Usage: coordinate-transform.py --file DOC --key KEY.tsv [--dry-run] [--index PATH] [--trace]
"""
import argparse, os, re, subprocess, sys
from collections import Counter

# The four PRODUCT trees, which are the trees tools/coordinate-count.py's oracle names. The private desk repo is not
# one of them: it carries pulled returns under docs/review/return-pulls, so indexing it makes every module ambiguous
# with a copy, and a token that resolves only into the private record is not a coordinate the public surface means.
TREES = ['/home/sandbox/work/gorav', '/home/sandbox/work/middots', '/home/sandbox/work/middots-mailing',
         '/home/sandbox/work/kni']
INDEX_CACHE = '/tmp/coord-index.txt'

# The maximal token: a path run from the earliest boundary, with an optional :line or :line-range suffix.
RUN = re.compile(r'(?<![\w./\-])([A-Za-z0-9_][A-Za-z0-9_.+\-]*(?:/[A-Za-z0-9_.+\-]*)*)(?::(\d{1,4}(?:-\d{1,4})?))?')
# "Ends with an extension" means an extension THESE TREES CARRY, read off the index rather than listed here: a fixed
# list goes stale, and a bare `\.[A-Za-z0-9]+` test makes `G-040b1..b4` and `SubtitleSchedule.issues` coordinates.
EXT = re.compile(r'\.[A-Za-z][A-Za-z0-9]{0,5}$')
KNOWN_EXT = set()
CMDLINE = re.compile(r'(^|\s)(bash|sh|python3?|\./|\$ )')


def tree_paths(index_path=INDEX_CACHE):
    """Every tree's tracked paths, keyed by tree. A token resolves inside the trees, so the index carries them apart."""
    if index_path and os.path.exists(index_path):
        out = {}
        for row in open(index_path, encoding='utf-8').read().split('\n'):
            if not row:
                continue
            tree, _, path = row.partition('\t')
            out.setdefault(tree, []).append(path)
        if out:
            return out
    return {t: subprocess.run(['git', '-C', t, 'ls-files'], capture_output=True, text=True).stdout.splitlines()
            for t in TREES}


def bridge_paths():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    return subprocess.run(['git', '-C', root, 'ls-files'], capture_output=True, text=True).stdout.splitlines()


class Index:
    """The trees, indexed once: every path and every directory, by suffix, with the tree that carries it.

    A directory token is a directory and not a file: `Sources/GorAVPlaybackCore` matches no tracked PATH, so a
    file-only index resolves it to nothing and the whole module-dir class looks unresolvable. It is resolved here
    against the directories the trees carry, and it is the reason this index knows both.
    """

    ARCHIVE = ('archive',)

    def __init__(self, paths_by_tree, own=None):
        global KNOWN_EXT
        self.files, self.dirs = {}, {}
        KNOWN_EXT = {p.rsplit('.', 1)[1] for paths in paths_by_tree.values() for p in paths
                     if '.' in p.rsplit('/', 1)[-1] and 1 <= len(p.rsplit('.', 1)[1]) <= 6}
        self.own_files, self.own_dirs = {}, {}
        for p in (own or []):        # what THIS repository carries: a name the bridge carries means the bridge's file
            parts = p.split('/')
            for i in range(len(parts)):
                self.own_files.setdefault('/'.join(parts[i:]), set()).add(p)
            for i in range(len(parts) - 1):
                self.own_dirs.setdefault('/'.join(parts[i:-1]), set()).add('/'.join(parts[:-1]))
        for tree, paths in paths_by_tree.items():
            for p in paths:
                if self.ARCHIVE[0] in p.split('/')[:-1]:
                    continue          # a copy inside an archive is not the tree (see the note below)
                parts = p.split('/')
                for i in range(len(parts)):
                    self.files.setdefault('/'.join(parts[i:]), set()).add((tree, p))
                for i in range(len(parts) - 1):
                    self.dirs.setdefault('/'.join(parts[i:-1]), set()).add((tree, '/'.join(parts[:-1])))

    def candidates(self, token):
        return sorted(self.files.get(token, set()))


class Transform:
    """One document's transform. A fresh instance per case in the corpus, so ref numbering is deterministic."""

    def __init__(self, index):
        self.index = index if isinstance(index, Index) else Index(index, own=bridge_paths())
        self.key = {}            # token -> ref
        self.next_ref = 1        # seeded from the document: a fresh ref-0001 in a file that already has ref-0535
                                 # would collide with a reference the name migration issued, and two refs meaning
                                 # different things is a silent wrong identity - the one thing the key exists to stop
        self.decisions = []      # (token, decision, reason, target)
        self.counts = Counter()

    # -- the classifier: shape first, then resolution ------------------------------------------------
    def resolve(self, token):
        # A COLLISION, COMPUTED RATHER THAN DECLARED (the name tool needed --declare-kind for this): if the bridge
        # itself carries this path, the document means the bridge's file. `QUEUE.md` resolves in a product tree only
        # because a product carries a file of that name; the bridge's own QUEUE.md is what the line is about.
        if self.index.own_files.get(token) or self.index.own_dirs.get(token):
            return 'untouched', 'bridge-own'
        files = sorted(self.index.files.get(token, set()))
        if len(files) == 1:
            return 'substitute', files[0][1]
        if len(files) > 1:
            return 'untouched', 'ambiguous'
        dirs = sorted(self.index.dirs.get(token, set()))
        if len(dirs) == 1:
            return 'substitute', dirs[0][1]
        if len(dirs) > 1:
            return 'untouched', 'ambiguous'
        return 'untouched', 'does-not-resolve'

    def classify(self, token, glob=False):
        ext = EXT.search(token)
        if not ('/' in token or (ext and ext.group(0)[1:] in KNOWN_EXT)):
            return 'untouched', 'not-a-coordinate', ''
        if glob:
            return 'untouched', 'glob', ''
        decision, why = self.resolve(token)
        return decision, why, (why if decision == 'substitute' else '')

    # -- the sweep ----------------------------------------------------------------------------------
    def transform_line(self, line, in_fence=False):
        if line.lstrip().startswith('>'):        # the note is not content; it is the record of itself
            return line
        cmd_ctx = bool(CMDLINE.search(line)) or in_fence or line.count('`') % 2 == 1

        def repl(m):
            tok, suffix = m.group(1), (':' + m.group(2) if m.group(2) else '')
            glob = m.string[m.end():m.end() + 1] == '*'      # the path continues as a pattern: a prefix is not a token
            decision, why, target = self.classify(tok, glob)
            self.counts['resolved'] += 1 if decision == 'substitute' else 0
            if decision == 'substitute':
                self.counts['substituted'] += 1
                if tok not in self.key:
                    self.key[tok] = 'ref-%04d' % self.next_ref
                    self.next_ref += 1
                self.decisions.append((tok + suffix, 'substituted', '', target))
                # a :line suffix is a parameter of the record and stays verbatim after the reference
                return (('[%s]' % self.key[tok]) if cmd_ctx else self.key[tok]) + suffix
            self.counts['untouched'] += 1
            self.counts['reason:' + why] += 1
            self.decisions.append((tok + suffix, 'untouched', why, ''))
            return tok + suffix

        return RUN.sub(repl, line)

    def transform_text(self, text):
        # the document's own highest ref is the floor; --seed raises it to the surface's highest when the caller knows it
        self.next_ref = max(self.next_ref, 1 + max([int(m) for m in re.findall(r'ref-(\d{4})', text)] or [0]))
        out, in_fence = [], False
        for line in text.split('\n'):
            if line.lstrip().startswith('```'):
                in_fence = not in_fence
                out.append(line)
                continue
            out.append(self.transform_line(line, in_fence))
        return '\n'.join(out)

    def report(self):
        reasons = ','.join('%s:%d' % (k.split(':', 1)[1], v) for k, v in sorted(self.counts.items())
                           if k.startswith('reason:'))
        issued = sorted(self.key.values())
        span = (' refs=%s..%s' % (issued[0], issued[-1])) if issued else ' refs=none'
        return ('resolved=%d substituted=%d untouched=%d reason=%s%s'
                % (self.counts['resolved'], self.counts['substituted'], self.counts['untouched'],
                   reasons or 'none', span))


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument('--file', required=True)
    ap.add_argument('--key', required=True)
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--index', default=INDEX_CACHE)
    ap.add_argument('--trace', action='store_true')
    ap.add_argument('--seed', type=int, default=0,
                    help='first reference number to issue. THE NAMESPACE IS THE WHOLE SURFACE, NOT ONE DOCUMENT: '
                         'refs are read across documents, so a number issued twice means two things. Pass the highest '
                         'ref on the surface (or in the existing key) plus one.')
    a = ap.parse_args(argv[1:])

    t = Transform(tree_paths(a.index))
    if a.seed:
        t.next_ref = a.seed
    text = open(a.file, encoding='utf-8').read()
    out = t.transform_text(text)
    if a.trace:
        for tok, decision, why, target in t.decisions:
            if decision == 'substituted' or why != 'not-a-coordinate':
                print('  %-12s %-14s %-18s %s' % (decision, why or '-', tok, target))
    print('COORDINATE_TRANSFORM %s %s' % (os.path.basename(a.file), t.report()))
    if a.dry_run:
        return 0
    open(a.file, 'w', encoding='utf-8').write(out)
    with open(a.key, 'a', encoding='utf-8') as fh:
        if not os.path.exists(a.key) or os.path.getsize(a.key) == 0:
            # THE DOCUMENT IS A KEY COLUMN: references are issued per document, seeded from that document's own
            # highest ref, so two documents can carry the same ref number for different things. A key that leaves the
            # document out cannot tell them apart, and the reader of the key would resolve a ref to the wrong path.
            fh.write('# document\treference\ttoken\tkind\tresolves_to (private key: uniform in public, distinguished here)\n')
        for tok, ref in t.key.items():
            # decisions carry the MAXIMAL token (`:line` included); the key is per path, so match on the path part
            target = [d[3] for d in t.decisions
                      if d[0].split(':')[0] == tok and d[1] == 'substituted'][0]
            fh.write('%s\t%s\t%s\tcoordinate\t%s\n' % (os.path.basename(a.file), ref, tok, target))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
