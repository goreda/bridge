#!/usr/bin/env python3
"""A row may not say `landed` unless the row itself carries the landing's coordinates.

2026-12-27 (main, after in2-226): the desk found a row written `landed` with an empty verdict_source, an empty
target_tree, an empty integrator and an empty verified_at, and a note that said the card was retired. No gate caught
it, because every gate asked about the verification TYPE and none asked whether the row says who landed it, where,
and when. A gate that reads one cell cannot see a row whose cells contradict each other; this one asks the shape.

Rules, and they are deliberately scoped:
- every `landed` row names its verdict_source and its verified_at;
- a `landed` row whose landing_verified is `recorded` or `witnessed` also names its target_tree and its integrator,
  and carries evidence in its verdict cell or in its note - a product file token, a named tree map, or a named
  measurement. Both mean the proof is not in this repository, so the row has to say where to look;
- a `landed` row whose landing_verified is `yes` is exempt from target_tree and integrator: its proof is a clearance
  ref that resolves in this repository, and check-dispatch-verdict already asks for it.

The subject is the ROW, not a cell (main, 2026-12-27 04:52). The first version of this check looked for the evidence
in the note alone and turned in2-222 red, although that row carries its product path in verdict_source and is right.
A gate that asks one cell for the evidence burns a correct row that keeps the evidence in another cell: the row is what
has to carry it, and which column carries it is the row's business.

Exit 0 green, 1 findings, 2 could not read its input.
"""
import pathlib
import re
import sys
import verdict_source as vresolve  # noqa: E402  (tools/ is the script directory)

ROOT = pathlib.Path(__file__).resolve().parent.parent
DISPATCH = ROOT / 'docs' / 'DISPATCH.tsv'
NOTES = ROOT / 'docs' / 'DISPATCH-NOTES.tsv'
FILE_TOKEN = re.compile(r'[\w./-]+\.(?:swift|py|ts|tsx|js|json|md|yml|yaml|sh)(?::\d+(?:-\d+)?)?')
NAMED = re.compile(r'(?i)tree map|measured \d{4}-\d{2}-\d{2}|content check')


def read(path):
    text = pathlib.Path(path).read_text(encoding='utf-8')
    lines = [l for l in text.split('\n') if l.strip()]
    head = lines[0].split('\t')
    return {h: n for n, h in enumerate(head)}, [l.split('\t') for l in lines[1:]]


def main():
    try:
        idx, rows = read(DISPATCH)
        _, notes = read(NOTES)
    except OSError as e:
        print('LANDED_SCHEMA_UNREADABLE %s' % e)
        return 2
    need = ('status', 'card', 'verdict_source', 'target_tree', 'integrator', 'verified_at', 'landing_verified')
    missing = [c for c in need if c not in idx]
    if missing:
        print('LANDED_SCHEMA_UNREADABLE header lacks %s' % ', '.join(missing))
        return 2
    # 2026-12-27 (the desk, after the peer's privacy review): a product path may not stand in a public cell - revision 38
    # of the desk rules puts it in the private assignment, and revision 35 says a public citation either resolves in this
    # tree or is a named measurement with no path. So this check may not demand a path here. For `recorded`, a debt row
    # that names the ref IS the location and the path lives on the private record.
    debt_cards = set()
    debt_path = ROOT / 'tools' / 'landed-no-landing-ref-debt.txt'
    if debt_path.exists():
        for ln in debt_path.read_text(encoding='utf-8').split('\n'):
            if ln.strip() and not ln.startswith('#'):
                debt_cards.add(ln.split('\t')[0].strip())
    by_card = {}
    for n in notes:
        if len(n) > 1:
            by_card.setdefault(n[0], []).append(n[1])
    findings, landed = [], 0
    for r in rows:
        if r[idx['status']].strip() != 'landed':
            continue
        landed += 1
        card = r[idx['card']].strip()
        ver = r[idx['landing_verified']].strip()
        for cell in ('verdict_source', 'verified_at'):
            if not r[idx[cell]].strip():
                findings.append('LANDED_SCHEMA_EMPTY %s %s is empty on a landed row' % (card, cell))
        if ver in ('recorded', 'witnessed'):
            for cell in ('target_tree', 'integrator'):
                if not r[idx[cell]].strip():
                    findings.append('LANDED_SCHEMA_EMPTY %s %s is empty on a landed row whose proof is elsewhere'
                                    % (card, cell))
            # the evidence may sit in the verdict cell or in the card's note; both are cells of the same row, and the
            # question is whether the row carries it, not which of the two columns won (in2-222 names its full product
            # path in verdict_source and keeps the note short).
            # One resolver for this field (tools/verdict_source.py): if the cell resolves as a citation, the row
            # carries its evidence whatever the prose around it says.
            if vresolve.resolve(r[idx['verdict_source']], card, ROOT)[0]:
                continue
            text = ' '.join([r[idx['verdict_source']]] + by_card.get(card, []))
            if not (card in debt_cards or FILE_TOKEN.search(text) or NAMED.search(text)):
                findings.append('LANDED_SCHEMA_NO_EVIDENCE %s landed_verified=recorded and neither the verdict cell '
                                'nor a note names a product file, a tree map or a measurement' % card)
    for f in findings:
        print(f)
    if findings:
        print('LANDED_SCHEMA_RED landed=%d findings=%d' % (landed, len(findings)))
        return 1
    print('LANDED_SCHEMA_OK landed=%d findings=0' % landed)
    return 0


if __name__ == '__main__':
    sys.exit(main())
