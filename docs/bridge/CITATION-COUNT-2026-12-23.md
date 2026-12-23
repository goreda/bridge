# Citation count, 2026-12-23, over a file that is no longer public

Measured between 09:37 and 09:42 today on `docs/bridge/DESK-RULES.md` at 6b0ab4296, when that file still carried the
207 numbered rules. The numbers below were true when taken. They are **not reproducible from the public tree**: at
11:31 the rules moved verbatim to `docs/bridge/RULES-ARCHIVE.md` and then that archive moved private, and a 25-rule
`docs/bridge/DESK-RULES.md` replaced them. They are recorded rather than deleted because a measurement of a file that
no longer exists publicly is still a fact about that file, and a reader who finds them needs to know which of the two
things they are.

## What was measured

- 204 numbered `## N.` headings, highest 208, four numbers absent (54, 98, 183, 194, and 60 after its move).
- Named: 348 commits and 175 document lines cite a rule number.
- Dead (named 0, applied 0): 29 - 2, 4, 5, 6, 11, 12, 13, 14, 15, 31, 35, 52, 53, 60, 91, 92, 94, 106, 108, 111,
  118, 119, 120, 156, 157, 165, 166, 167, 204.
- Decorative (named > 0, applied 0): 25, of which six are cited in a commit - 7, 117, 147, 198, 201, 205 - and
  nineteen only in a document.
- Binding (applied > 0): 150.

## The retraction

The 150 was produced by a proxy: a commit that names a rule and changes a path the rule's own text names, or a
`tools/check-*` file, or the rules file. A stricter count from the tools seat reads 16 rules cited by a tool or test,
36 more cited by three or more commits with no tool, and 152 neither. The proxy over-counted badly and the 150 is
withdrawn; it is here only so the record shows what was said and what replaced it.

## What survives

The file grew by accretion, not by duplication: the only restatement found was one pair at 22 percent body overlap,
so a consolidation looking for duplicates would have found nothing. That finding does not depend on which count is
used.

## The rule that came out of it

Rule 208 - a return that carries bytes carries its target tree and its integrator, and words alone are not a return -
is now doctrine rule 22, and its checker, its grandfather list and its count are unchanged and still run in precut.
