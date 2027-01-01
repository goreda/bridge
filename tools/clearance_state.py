"""One rule for what a clearance row's state is, so every tool that derives the column derives it the same way.

Rule 45: a clearance is bound to one exact ref. A re-grant row is the only way a clearance crosses a change of ref,
and it is a clearance only when it names the ref of the dispatch row it covers - a well-formed ref is a shape, not a
match (main, 2026-12-26 22:01). Two tools derived this field: the column sync tested the shape, the re-grant check
tested membership, and 1ns found the column still accepting a ref that was never the row's pin (2026-12-26 22:17).
"""
import hashlib
import io
import pathlib
import re

FULL_REF = re.compile(r'^[0-9a-f]{40}$')
REGRANT = re.compile(r'(?i)(cleared by hand|granted again|regrant)')


DEAD_STATUS = ('superseded', 'void', 'withdrawn')


def split_pins(dispatch_rows):
    """(live, superseded) per card from the dispatch rows.

    A pin another row supersedes - or the pin of a row whose status says it is no longer sending - is a ref that
    says which cut the card once had, not which cut a row sends now. The set and the row are not the same thing
    (main, 2026-12-26 22:24), so the reduction lives here and every caller takes its pins from it.
    """
    live, dead = {}, {}
    for r in dispatch_rows:
        card = (r.get('card') or '').strip()
        pin = (r.get('packet_commit') or '').strip().lower()
        if not card or not pin:
            continue
        live.setdefault(card, set()).add(pin)
        if (r.get('status') or '').strip() in DEAD_STATUS:
            dead.setdefault(card, set()).add(pin)
        sup = (r.get('superseded_packet_commit') or '').strip().lower()
        if sup:
            dead.setdefault(card, set()).add(sup)
    for card, pins in dead.items():
        live[card] = live.get(card, set()) - pins
    return live, dead


def is_regrant(note):
    return bool(REGRANT.search(note or ''))


def shape_ok(ref):
    return bool(FULL_REF.match((ref or '').strip().lower()))


def in_pins(ref, pins):
    return (ref or '').strip().lower() in (pins or set())


def regrant_state(ref, pins):
    """The state a re-grant row carries: cleared only at a full ref that is one of the covered row's pins."""
    return 'cleared' if shape_ok(ref) and in_pins(ref, pins) else 'not-asked'


# ---- Legacy cells: a row at a commit, and what a writer must do when it rewrites that row -------------------------
#
# 2027-01-01 (main): binding a legacy value to the row that carried it at the base is right for a person and a trap
# for a tool. Three writers rewrite ledger rows in place (sync-clearance-column.py, write-landing-row.py,
# return-to-custody.py) and every one of them is aimed at rows that carry legacy cells: 295 legacy rows, 292 still
# waiting for returned_at, all 295 still without a landing_commit, 205 in the clearance writer's live set. Measured:
# one landing write on a legacy row reddened the column gate for a reason unrelated to the landing. A wrong red ends
# trust in the gate, so the fix belongs here - in the writer, at the moment it moves the row - not in the gate.

DOCS = pathlib.Path(__file__).resolve().parent.parent / 'docs'
SPEC = DOCS / 'DISPATCH-COLUMN-SHAPES.tsv'
LEGACY = DOCS / 'DISPATCH-COLUMN-LEGACY.tsv'


def spec_rules(path=None):
    """column -> {legacy_rule, normalize} from docs/DISPATCH-COLUMN-SHAPES.tsv."""
    path = pathlib.Path(path) if path else SPEC
    lines = [l for l in io.open(path, encoding='utf-8').read().split('\n') if l.strip() and not l.startswith('#')]
    if not lines:
        return {}
    head = lines[0].split('\t')
    out = {}
    for line in lines[1:]:
        r = dict(zip(head, line.split('\t')))
        col = (r.get('column') or '').strip()
        if col:
            out[col] = {'legacy_rule': (r.get('legacy_rule') or '').strip(),
                        'normalize': (r.get('normalize') or '').strip()}
    return out


def load_legacy(path=None):
    """(row_sha256, column) -> value: the legacy cells as they stood at the base commit."""
    path = pathlib.Path(path) if path else LEGACY
    if not path.exists():
        return {}
    out = {}
    for line in io.open(path, encoding='utf-8').read().split('\n'):
        if not line.strip() or line.startswith('#') or line.startswith('row_sha256'):
            continue
        parts = line.split('\t')
        if len(parts) >= 3 and parts[0].strip() and parts[1].strip():
            out[(parts[0].strip(), parts[1].strip())] = parts[2]
    return out


def save_legacy(entries, path=None):
    path = pathlib.Path(path) if path else LEGACY
    kept = [l for l in io.open(path, encoding='utf-8').read().split('\n') if l.startswith('#')] if path.exists() else []
    with io.open(path, 'w', encoding='utf-8', newline='') as f:
        for line in kept:
            f.write(line + '\n')
        f.write('row_sha256\tcolumn\tvalue\n')
        for (rh, col) in sorted(entries):
            f.write('%s\t%s\t%s\n' % (rh, col, entries[(rh, col)]))


def normalize_value(column, value, rules=None):
    """(new_value, how). how is 'normalized', 'unmovable', or 'not-legacy'."""
    rules = rules if rules is not None else spec_rules()
    r = rules.get(column) or {}
    leg, norm = r.get('legacy_rule'), r.get('normalize')
    if not leg or not value or not re.match(leg, value):
        return value, 'not-legacy'
    if not norm or '=>' not in norm:
        return value, 'unmovable'
    pat, rep = norm.split('=>', 1)
    new = re.sub(pat, rep, value)
    return (new, 'normalized') if new != value else (value, 'unmovable')


def carry_legacy(old_lines, new_lines, legacy_path=None, spec_path=None, normalize=True):
    """Bring the legacy cells of every row a writer rewrote up to the contract, or move their binding.

    A writer that rewrites a row changes its line and with it the sha256 the baseline knows. Two honest outcomes:
    normalize the legacy value into the declared shape (lossless: `+HHMM` gains its colon, `packet=<hex> unnamed`
    becomes the commit the column means), or move the existing binding from the old line to the new one when the
    value cannot be normalized without inventing one. A binding is only ever moved, never created, so the legacy
    count can fall but cannot grow, and the gate is not loosened by a single line.

    `normalize=False` is for the writer that changed the SHAPE of the file without changing a cell - appending a
    column rewrites every line, and normalizing on that pass would migrate 293 legacy values in one run for a
    reason that has nothing to do with the tool's job. Bindings still move; no value is rewritten.
    """
    rules = spec_rules(spec_path) if normalize else {}
    base = load_legacy(legacy_path)
    header = new_lines[0].split('\t') if new_lines else []
    normalized = carried = 0
    moved = []
    for i in range(min(len(old_lines), len(new_lines))):
        old, new = old_lines[i], new_lines[i]
        if i == 0 or old == new:
            continue
        old_sha = hashlib.sha256(old.encode('utf-8')).hexdigest()
        new_sha = hashlib.sha256(new.encode('utf-8')).hexdigest()
        cells = new.split('\t')
        old_cells = old.split('\t')
        for j, col in enumerate(header):
            key = (old_sha, col)
            if key not in base or j >= len(old_cells):
                continue
            value = old_cells[j]
            if j < len(cells) and cells[j] != value:
                continue  # the writer changed this cell itself; the declared shape judges what it wrote
            new_value, how = normalize_value(col, value, rules)
            if how == 'normalized':
                while len(cells) <= j:
                    cells.append('')
                cells[j] = new_value
                base.pop(key)
                normalized += 1
                moved.append((col, value, new_value, 'normalized'))
            else:
                base.pop(key)
                base[(new_sha, col)] = value
                carried += 1
                moved.append((col, value, value, 'carried'))
        new_lines[i] = '\t'.join(cells)
    if normalized or carried:
        save_legacy(base, legacy_path)
    return new_lines, {'normalized': normalized, 'carried': carried, 'moved': moved}


def legacy_report(tag, report):
    """One line a caller prints after a write, so the migration is visible and not a silent green."""
    if not report['normalized'] and not report['carried']:
        return '%s_LEGACY rows=0' % tag
    shown = report['moved'][:5]
    parts = ['%s=%s->%s(%s)' % (c, v, n, h) for c, v, n, h in shown]
    if len(report['moved']) > len(shown):
        parts.append('+%d more' % (len(report['moved']) - len(shown)))
    return '%s_LEGACY normalized=%d carried=%d %s' % (tag, report['normalized'], report['carried'], ' '.join(parts))
