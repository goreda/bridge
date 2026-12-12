# Promotion record: 1ns-297, one card walked to the wall

Written 2026-12-12 15:25 under architect 2447's ask: take one card end to end and record what happens at each
step. `1ns-297` was chosen because it is single-file, it ships both arms of its own change, and it breaks no
existing test - so every step below is a measurement, not a plan.

## The steps, and where each one stops

**1. The card is on bridge main.** `packets/dia-20261212-0620/1ns-297/TASK.md` - `git cat-file -e
origin/main:...` passes. **Done.**

**2. The croupier has its rows.** Four rows in `docs/CROUPIER.tsv`, placed `2026-12-12T06:21:01+03:00`, one
per file. `pulled_at` is empty. **Done** (placed), **not** pulled.

**3. The change against gorav main exists, and it applies.** The packet's base file
`files/TapCropDetector.base.swift` is **sha256 `648d03d4...`, 235 lines** - and gorav main's
`Sources/GorAVPlaybackCore/TapCropDetector.swift` is the same file: 11,344 B, 236 newlines, equal to the base
after the API extractor's newline is removed. The packet's patched file is **`5cf5b3cd...`, 303 lines**.
Diffing main's bytes against the patched file gives `promotion/1ns-297.patch`
(sha256 `6f40d797aedede2cb11f4717e48e7544906916fd26af8506207e0e745c0ebe74`), **88 insertions, 20 deletions, one file**, and `git apply --check` passes against a tree seeded
with gorav main's bytes. **Done.**

**4. The push.** **This is the wall.** The desk cannot open a branch on `goreda/gorav`: the repository is
private and `git clone https://github.com/goreda/gorav.git` answers `could not read Username for
'https://github.com': terminal prompts disabled` - there is no checkout to commit into and no credential to
push with. The merge queue is a runner outside the desk's surface; the desk can see that a run was assigned to
a card (2445r C names run `48931937672` for `in2-205`) but cannot start, read or re-run one.

**5. gorav main.** Today it carries the **base**, not the change: the file is byte-equal to
`TapCropDetector.base.swift` once the extractor's newline is accounted for. So the card is **not merged**, and
nothing about step 4 is hypothetical.

## What this record is for

`promotion/1ns-297.patch` is the artifact the next holder of the push needs: it applies to gorav main as it
stands, it is one file, and its two arms are both in the card. Whoever can open the branch and run the queue
takes this patch, and the remaining steps are theirs - which is exactly the boundary the desk has been
describing all day in prose, now with a file behind it.

## What is not claimed

- **No run.** Neither arm was executed here: `TapCropDetector` lives in `GorAVPlaybackCore`, which needs the
  package graph the desk does not have a checkout of. The acceptance for this card is a lab run, and this
  record does not stand in for one.
- **No merge.** Nothing was pushed, nothing was queued, and gorav main is unchanged by this record.
