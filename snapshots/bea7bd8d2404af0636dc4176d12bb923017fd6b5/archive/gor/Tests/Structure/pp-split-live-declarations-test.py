#!/usr/bin/env python3
"""LIVE declaration constraint for the split PPController parts. Separate from pp-split-helper-test (historical pure-move equality, which stays as is).
Checks: historical (kind,name) multiset kept in the live parts; live minus historical == the recorded additions in Tests/Structure/pp-split-additions.json exactly;
each addition pins the exact declaration text bytes (lexically balanced extraction) + conformance signature, is absent from the historical text, has unique id and non-empty lineage.
Crop-guard scope (aa decision 2026-12-08, option b): the crop extraction is documented as an epoch event in the same registry, not as an addition (historical move, not new code; no schema loosening, no live-view expansion). Each crop_guard pin binds one moved declaration's exact bytes to its carrier file and forbids its reintroduction into the live parts.
CLAIM LIMITS (not a historical proof, not an API audit):
(a) "historical" = fixture bytes only for fixture-backed parts; fixtureless parts use LIVE bytes as fallback, which is NOT historical verification. The multiset check covers fixture-backed parts only and does not mean the whole historical source is preserved.
(b) A (kind,name) multiset generally misses a signature change of another declaration with the same name; only the one recorded extension is signature+hash pinned. This is not a hash audit of the Swift API.
(c) The declaration scan is a line regex: lines inside comments/strings are not parsed as declarations. Only body extraction is lexical. This is not a Swift parser.
(d) An addition's original/part fields are NOT bound in check(): matching is global over all parts. More records need a part-id mapping."""
import hashlib, importlib.util, json, pathlib, re, sys
from collections import Counter
R = pathlib.Path(__file__).resolve().parents[2]
DECL = re.compile(r'^(?:@\w+ )*(?:(?:public|internal|private|fileprivate|final|open) )*(class|struct|enum|protocol|extension|actor|typealias) +([A-Za-z_][A-Za-z0-9_.]*)')
SHA = lambda s: hashlib.sha256(s.encode()).hexdigest()

def extract(text, start):
    """Declaration text from start to the end of its balanced {} block (lexical: // and nested /* */ comments, "..." and \"\"\"...\"\"\" strings skipped). No brace: to end of line."""
    i, n, depth, seen = start, len(text), 0, False
    while i < n:
        c = text[i]
        if text.startswith('//', i):
            i = text.find('\n', i); i = n if i < 0 else i; continue
        if text.startswith('/*', i):
            lvl = 1; i += 2
            while i < n and lvl:
                if text.startswith('/*', i): lvl += 1; i += 2
                elif text.startswith('*/', i): lvl -= 1; i += 2
                else: i += 1
            continue
        if text.startswith('"""', i):
            j = i + 3
            while j < n and not (text.startswith('"""', j) and text[j-1] != '\\'): j += 1
            i = j + 3; continue
        if c == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == '\\' else 1
            i = j + 1; continue
        if c == '{': depth += 1; seen = True
        elif c == '}':
            depth -= 1
            if seen and depth == 0: return text[start:i + 1]
        elif c == '\n' and not seen: return text[start:i]
        i += 1
    return text[start:]

def decls(text):
    out, pos = [], 0
    for line in text.split('\n'):
        d = DECL.match(line)
        if d:
            body = extract(text, pos); sig = body.split('{', 1)[0].strip()
            out.append((d.group(1), d.group(2), sig, SHA(body)))
        pos += len(line) + 1
    return out

def check(hist_text, live_texts, additions, guard=None, guard_text=''):
    guard = guard or []
    hist = decls(hist_text); live = [d for t in live_texts for d in decls(t)]
    hc, lc = Counter(d[:2] for d in hist), Counter(d[:2] for d in live)
    assert not (hc - lc), ('historical declaration lost', sorted((hc - lc).items()))
    ids = [a['id'] for a in additions]
    assert len(ids) == len(set(ids)), 'duplicate addition id'
    for a in additions:
        assert isinstance(a.get('lineage'), list) and a['lineage'] and all(re.fullmatch(r'[0-9a-f]{8,40}', c) for c in a['lineage']), ('lineage', a['id'])
        assert a.get('conformance') and a['conformance'] in a.get('signature', ''), ('conformance not in signature', a['id'])
    ac = Counter((a['kind'], a['name']) for a in additions)
    assert lc - hc == ac and not (ac - (lc - hc)), ('live additions differ from recorded', sorted((lc - hc).items()), sorted(ac.items()))
    histsha = {d[3] for d in hist}
    livesha = Counter(d[3] for d in live)
    for a in additions:
        assert a['declaration_sha256'] not in histsha, ('addition is a historical declaration', a['id'])
        match = [d for d in live if d[:2] == (a['kind'], a['name']) and d[3] == a['declaration_sha256'] and d[2] == a['signature']]
        assert len(match) == 1 and livesha[a['declaration_sha256']] == 1, ('addition bytes not found exactly once', a['id'])
    gids = [g['id'] for g in guard]
    assert len(gids) == len(set(gids)), 'duplicate crop-guard pin id'
    gdecls = decls(guard_text)
    for g in guard:
        assert isinstance(g.get('lineage'), list) and g['lineage'] and all(re.fullmatch(r'[0-9a-f]{8,40}', c) for c in g['lineage']), ('lineage', g['id'])
        assert g.get('conformance') and g['conformance'] in g.get('signature', ''), ('conformance not in signature', g['id'])
        assert g['declaration_sha256'] not in histsha, ('crop-guard pin is a historical declaration', g['id'])
        match = [d for d in gdecls if d[:2] == (g['kind'], g['name']) and d[3] == g['declaration_sha256'] and d[2] == g['signature']]
        assert len(match) == 1, ('crop-guard pin bytes not found exactly once in carrier', g['id'])
        assert not any(d[:2] == (g['kind'], g['name']) and d[3] == g['declaration_sha256'] for d in live), ('crop-guard declaration reintroduced into live parts', g['id'])

def load_tree(root):
    spec = importlib.util.spec_from_file_location('pp_split', root / 'Tests/Structure/pp_split.py'); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    man = json.loads((root / 'Tests/Structure/pp-split-manifest.json').read_text())['files']
    live = [m.part_text(root, p['file']) for n in sorted(man) for p in man[n]['parts']]
    # historical view per part: the recorded fixture bytes when a part has one, else the live bytes (LIMIT: a fixtureless part's historical text is not
    # independently available while its body_lines guard is red, so its drift is not detected here)
    hist = '\n'.join((root / p['historical_fixture']).read_text() if 'historical_fixture' in p else m.part_text(root, p['file']) for n in sorted(man) for p in man[n]['parts'])
    return hist, live

if __name__ == '__main__':
    reg = json.loads((R / 'Tests/Structure/pp-split-additions.json').read_text())
    add, guard, epochs = reg['additions'], reg['crop_guard'], reg['epoch_events']
    assert any(e.get('kind') == 'epoch' and g['id'] in e.get('moved_declarations', []) for e in epochs for g in [guard[0]]), 'crop extraction epoch event not documented'
    hist, live = load_tree(R)
    crop = (R / guard[0]['carrier']).read_text()
    check(hist, live, add, guard, crop)
    G = guard[0]; LINE = 'extension PPController: PlayerCommandTransport {}'
    assert LINE in crop
    def mut(name, h=hist, l=None, a=None, g=None, c=None):
        l = live if l is None else l; a = add if a is None else a
        g = guard if g is None else g; c = crop if c is None else c
        try: check(h, l, a, g, c)
        except AssertionError: return
        print('FAIL mutant not rejected:', name); sys.exit(1)
    mut('unregistered-extra-extension', l=live + ['extension PPController: Sendable {}\n'])
    mut('guard-pin-line-removed', c=crop.replace(LINE + '\n', ''))
    mut('guard-pin-reintroduced-into-parts', l=live + [LINE + '\n'])
    mut('body-hash-changed', g=[dict(G, declaration_sha256='0' * 64)])
    mut('historical-lost-equal-count-added', h=hist + '\nfinal class GhostHistorical {}\n', l=live + ['final class OtherGhost {}\n'])
    mut('record-names-historical-declaration', h=hist + '\n' + LINE + '\n')
    mut('lineage-empty', g=[dict(G, lineage=[])])
    mut('same-name-other-conformance', c=crop.replace(LINE, 'extension PPController: Equatable {}'))
    mut('duplicate-id', g=[G, dict(G)])
    mut('conformance-not-in-signature', g=[dict(G, conformance='Other')])
    mut('same-name-extension-with-body-swapped', c=crop.replace(LINE, 'extension PPController: PlayerCommandTransport { var x = 1 }'))
    print('PASS live declarations: %d recorded addition(s), %d crop-guard pin(s) in %s, epoch event documented, 11 mutants REJECT; limits: fixtureless parts hist=live (not historical proof), name multiset only, regex scan, part field unbound' % (len(add), len(guard), G['carrier']))
