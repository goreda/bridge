# The automatic lab feed

Built 2026-12-19 under the owner's order that night: *"otomatik besleme sistemi kurun"*, *"iş çıkarmalı.
iş ürüne girmeli"*, *"sistemi böyle kurun"* and *"zincirin hiç bir kısmında takılma olmamalı"*.

One command per cycle, from the repository root:

    python3 docs/feed/feed.py round

A round runs the five parts below in order and prints one line. It exits 0 on a clean round and 1 when
any link of the chain is stalled. A round that changes a file is worth a commit; a round that changes
nothing writes nothing (the repository's no-records rule).

## The chain, and the file each part owns

| Part | Reads | Writes | What it guarantees |
| --- | --- | --- | --- |
| `mine` | product source (`--product`, `$FEED_PRODUCT`, `/home/sandbox/work/gorav`, else the newest `snapshots/main-bytes/gorav-*`) | `pool.tsv`, `mined.tsv` | each lab has a standing pool of candidates; a line judged once is never judged again |
| `cut` | `specs/<card>/` | `packets/dia-<ts>/<card>/` | a card is cut only with a real gap and a named acceptance test, and its packet builds on its own |
| `intake` | `returns/inbox/<lab>/<id>/`, `returns/<id>/` | `returns.tsv`, `answers/<card>.md` | every return is applied or answered with a written reason; every card has a return path |
| `measure` | `docs/DISPATCH.tsv`, `returns.tsv`, `pool.tsv`, product | `rounds.tsv` | per lab, per round: placed, claimed, returned, applied |
| `stalls` | all of the above | `STALLS.md` | every stalled link is named with the fix this round attempted |

**Applied is the only number that counts as progress.** Placed, claimed and returned are diagnostics.

## mine - the seam pool

A candidate is one line of product source in one of the seam classes the desk already works in: a
failure that arrives as a plausible value.

| Class | Pattern | What it hides |
| --- | --- | --- |
| `nullable-default` | `?? 0` / `?? ""` / `?? []` | a missing value becomes a plausible default |
| `success-on-noop` | `else { return true }` | a call that did not run answers success |
| `refusal-no-reason` | `else { return false }` | a refusal is answered without a reason |
| `discarded-throw` | `try?` | a thrown failure is discarded |
| `silent-catch` | `catch {` | a caught failure is dropped |
| `nil-for-failure` | `guard ... else { return nil }` | absence is indistinguishable from failure |
| `empty-for-failure` | `else { return 0 }` / `[]` / `""` | an empty value stands in for a failure |

A row carries the file, the line number, the **sha1 of the line's text** and the file's sha256 at the
tree it was read from. The line hash, not the line number, is the identity: a line that moves is still
the same candidate, and a line whose text changed is a different one and may be mined again.

`mined.tsv` records every line ever judged, whatever became of it, so a line that was rejected or
applied is never mined a second time. When a cut card's post-image is in the product, its line is
`applied` - not a candidate.

The floor is three candidates per lab (desk rule 3: a queue below three cut-ready is refilled in the
same round). A round mines at most two candidates per file and eight new rows per lab, so one file
cannot flood the pool.

## cut - a packet that stands alone

A card is cut from `docs/feed/specs/<card>/`:

    SPEC.json          card, lab, title, files, tests, acceptance, expect
    patched/<path>     the product file as it will be after the fix, at its product-relative path
    tests/<name>.swift the acceptance test

The cutter refuses, with the reason, when the spec has no test or no patched file. That is the
"nothing invented as a card" rule enforced by the program: a card is a named gap plus a named test.

It then assembles the packet so that the lab needs nothing from the private repository:

1. resolves the card's module from the product's own `Package.swift` (the manifest, never a header),
2. copies every file of that module and of every module it depends on, transitively,
3. drops the patched file over its product path,
4. writes a `Package.swift` declaring one target per module plus an executable `run` target,
5. checks that every `import` in the packet resolves to a declared target or a system module, and
   refuses the cut, naming the module, when it does not,
6. writes `MANIFEST.tsv` (path, bytes, sha256, role) and `run.sh` - one command, `sh run.sh`.

Without a Swift toolchain the packet is **NOT_RUN** and its `TASK.md` says so. The program never
claims a run it did not see.

Before cutting, the candidate's line is re-read at the same hash. If the tree moved, the row is marked
`stale` and is not cut against bytes nobody can identify.

## intake - applied or answered, never unread

Every directory under `returns/inbox/<lab>/` and `returns/<id>/` is recorded in `returns.tsv` with:

- `failed-verification` - `SHA256SUMS` present and a file does not match; not mirrored;
- `not-run` - no `toolchain:` line, so the return carries no run of its own;
- `taken` - the return carries the lab's own `toolchain:` line (desk rule 72);
- `recut` - the return reports a missing module or file, named in the note;
- `applied` - the card's post-image is in the product.

An inbox return that verifies is mirrored to `returns/<id>/` with a `DESK-NOTE.txt`, the archive's
shape. A return that is not applied and is still live gets `answers/<card>.md` with the reason, so no
return sits unread.

## measure - the four numbers

Per lab, per round, cumulative and delta against the previous round:

- **placed** - cards in `docs/DISPATCH.tsv` for that lab (the placement record);
- **claimed** - placed cards whose return carries a `toolchain:` line;
- **returned** - placed cards with any return directory;
- **applied** - pool cards whose post-image sha256 is the product file's sha256 at this round's tree.

`applied` is unmeasurable without a product tree, and is then reported as unmeasurable, never as zero.

## stalls - a stall is a defect, not news

| Link | Stall | Fix attempted in the same round |
| --- | --- | --- |
| `seam-pool` | a lab below its floor | mining ran; if the pool is still short the line says a new lane is needed |
| `cut` | a candidate older than one round with no packet | spec present: cut this round; no spec: the acceptance test is named as the missing part |
| `claim` | a card placed more than one round ago with no claim | one card line re-stated in the lab's queue by the operator |
| `return` | a card placed more than six hours ago with no return | one status line owed to the lab's inbox by the operator |
| `intake` | a return older than thirty minutes not applied | answered in `answers/` this round; applied next |

Only cards placed inside the last 24 hours are live for the claim and return links; the archive's 593
dispatches are the baseline, not a stall list. The total is always printed, the printed lines are
capped at 40, and the full list is in `STALLS.md`.

## Where it plugs in

- The 5-minute lane (`lab kart akışı`, the desk seat) and the desk croupier stay the operators: the
  lane runs `round` each cycle, acts on the `STALL` lines, and commits what changed.
- The desk writes the spec (the acceptance test is the one authored input); everything after that is
  mechanical. `feed.py propose` writes the skeleton for every candidate - the gap line, the base ref
  and sha256, the resolved module, the measured call-site count and the patched file copied from the
  base - so the authored part is two edits: the patch and the test.
- `feed.py reject <card> --reason "..."` kills a candidate and writes the reason into `mined.tsv`,
  so a line that does not deserve a card is never proposed again.
- `feed.py recut <card> --missing <Module>` rebuilds a packet whose solver reported a missing module,
  as a new revision beside the old one.
- The product tree the round reads is named in every row it writes. A round run from a snapshot says
  so in `product_ref`, and its candidates must be re-read at the live tip before a cut.

## The pool's two halves

The bridge is public, so `pool.tsv` carries identity and state and nothing else: `card`, `lab`, `state`,
`title` (the failure class the candidate was mined for, never a location), `updated`. The coordinates a
cut needs - the product path, the line number, the line's sha1, the base and post sha256, the
`product_ref`, the note, the consumer count and the miner that found it - live in the private store
beside the private assignments:

    .private/pool-coordinates.tsv        (git-ignored; $FEED_POOL_COORDS overrides the path)
    .private/mined.tsv                   every product line ever judged, so nothing is judged twice
                                         (git-ignored; $FEED_MINED_PATH overrides the path)
    .private/placed-digests.tsv          the bytes each placement carried: post, legacy payload and
                                         superseded manifest sha256, keyed by card and packet
                                         (git-ignored; $FEED_PLACED_DIGESTS overrides the path)
    .private/returns-missing.tsv         which expected files a return directory was missing, keyed by
                                         card and directory; the public row counts them
                                         (git-ignored; $FEED_RETURNS_MISSING overrides the path)
    .private/apply-sha.tsv               the file a card is about, its base, live and post sha256, the
                                         landing head and build, and the landing note, keyed by card
                                         (git-ignored; $FEED_APPLY_SHA overrides the path)
    .private/rounds-product-ref.tsv      the product tree each round measured, keyed by round and lab
                                         (git-ignored; $FEED_ROUNDS_PRODUCT_REF overrides the path)
    .private/area-debt-ref.tsv           the product revision each area-debt row was opened against,
                                         keyed by target and test (git-ignored; $FEED_DEBT_REF)

A split is done by `tools/migrate-feed-ledger.py`, not by hand: it takes the ledger file as it was
before the split, writes both halves, and then compares the non-empty value count of every column
before and after - a column that loses one value fails the step. That mechanism exists because the
apply.tsv split wrote its private store from the already-narrowed public file and blanked the three
landing shas and five notes; only attention caught it.

`docs/feed/poolstore.py` joins the two on `card`, so `read_pool()` returns the row a caller already
knew and `write_pool(rows)` splits it again. A clone without the private half cannot cut - it is not a
clone that publishes. `tools/check-feed-coordinates.py` fails the cut when a public feed ledger names a
path, a line, a digest or a product reference; the ledgers that carried them before the gate went in
are counted in `tools/feed-coordinates-baseline.txt` and may only shrink.

## Card ids: the feed owns 1ns-4xx and in2-3xx

The desk keeps `1ns-3xx` and `in2-2xx`. The feed issues only `1ns-400+` and `in2-300+`, and `cut`
refuses a spec whose id is in the desk's block. A candidate spec (`cand-...`) becomes a card when it is
renamed to a free id in the feed's block; the refusal names the next free one.

## Files

    feed.py        the program (Python 3 standard library only)
    pool.tsv       standing candidates, one row per candidate: card, lab, state, title, updated
    poolstore.py   the pool's two halves: the row above on the bridge, its coordinates off it
    returns.tsv    every return directory, with its state and its path
    rounds.tsv     the measurement, one row per lab per round
    STALLS.md      appended stall lines: link, subject, detail, fix attempted
    specs/         card specs (authored: the gap's test)
    answers/       the written reason for every live return that is not applied

## The application line - `apply.py`

`feed.py` counts a card as applied only when it is on the product's main. `apply.py` is the program that
takes it there, one card at a time, and it is the only place the five states are written:

    python3 docs/feed/apply.py carry <card> --product <gorav checkout> --ref <sha>
    python3 docs/feed/apply.py status

| State | The evidence it is written with |
| --- | --- |
| `intake` | `SHA256SUMS` / `MANIFEST.tsv` verified file by file, the acceptance test named, its expect line recorded |
| `applied` | the card's base sha256 checked against the live product file; a mismatch is a three-way merge, and a conflict is written down as the exact hunks and goes back as a recut |
| `tested` | the card's test built against the live module with the post-image dropped in (`ALL_CHECKS_PASS n=...`), the red arm (the unpatched file must fail the same test), and the product's own test targets for the module: a red that is already red on the base is the product's debt and is named, a red the patch introduces stops the card |
| `landed` | the tested post-image merged to the product's main, the post-image sha256 read again at the tip, and the Mac compile receipt for the same sha named |
| `delivered` | the vendored tree on the delivery branch and the build that carries it green on the owner's path |

`apply.tsv` is the state record: one row per card, monotone, with the `stuck` column naming the first link
the card has not passed. `measure` reads it - `applied` counts only `landed` and `delivered`, one card once -
and `stalls` prints one line per held card naming that link.

A state is never written without its evidence. A step that cannot run says so and leaves the card where it
was; nothing here claims a run it did not see.

### Two rules the desk set on 2026-12-19

1. **A card is cut at the live tip.** A spec whose `base_ref` is a snapshot the product has moved past
   is refused at intake with both shas named: the cutter read a tree main has left, and that is the
   cutter's defect, not something a merge has to absorb. `apply.py recut <card>` re-cuts it onto the
   live bytes by three-way merge and writes the result as `<card>-r2` with its provenance in
   `SPEC.json`; a conflict is refused, never guessed.
2. **Product debt is not inherited.** An area test that is already red on the base is recorded in
   `area-debt.tsv` (target, the failing test, the sha it was first seen at, `open`). A card whose own
   file is the subject of an open debt is held at intake with the debt named, so the debt is fixed
   first and the card is not blamed for it.
