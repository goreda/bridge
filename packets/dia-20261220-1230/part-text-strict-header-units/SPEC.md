# part-text-strict-header-units

Project: gor. Kind: test rewrite.

One claim: the canonical 4-line station header rule is enforced by `tools/check-structure.sh` for the two live Subtitles
units `LiveCaption.swift` and `SubtitleView.swift`, and four mutations of that header are caught by it in
`--changed-files` mode: an extra comment after the header (`header: extra content above imports`), an extra comment
before it and a dropped `Uses:` line (`header: missing/inexact 4-line header`), and a renamed topic (a header-class
violation naming the file). The canonical pair carries no header-class violation.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## Why the old test is gone

`Tests/Structure/part-text-strict-header-test.py` ran on pp-split parts: it hashed `pp_split.part_text` output and
compared it with a manifest. Ten parts, none carrying a per-part hash, and none beginning with a 4-line header - both of
its inputs are gone. It cannot be repointed; it is rewritten here against the owner of the rule.

## The two units, and where they live

Both come from the tree at product commit `bea7bd8d...` (branch `mac-source-sync-20261103`), published to the bridge at
`5df9cf6c`, where each carries the real 4-line header. In the tree the bridge calls LATEST (product commit `2ddfc14e...`,
published `2026-11-22`) neither unit carries it.

**Evidence limit, stated.** The product repository is not on the bridge, so ancestry cannot be computed: "LATEST is the
older tree" rests on two measurements - its `LiveCaption.swift` is a strict subset of the bea7bd8d one (638 lines against
744, missing the whisper manifest/install section), and its bridge publication date is a month earlier. Neither is an
ancestry proof, and no card should read this one as saying which commit is newer in the product's own history.

## The mode the rule runs in

`check-structure.sh:261` is `if g12: continue`: on a whole gor tree the per-file gor checks - the header rule among them -
are replaced by gate 12. The header rule is therefore applied in `--changed-files` mode, and that is a decision, not an
oversight (main, 2026-12-20 12:25: checking every file's header on every run would keep the gate red for old files
forever). The desk's copy of the tool is pinned byte-for-byte; a snapshot is not edited.

## What the run proves, and what it does not

Six checks: the canonical pair, then five mutants, each on a fresh tree built from the packet's own files. Four mutants
produce a header-class violation; the fifth - one deleted body line - produces none, because the header rule reads the
first four lines. That is measured here, not assumed, and it is the one place this test is narrower than the old one:
the old test caught a body edit by comparing bytes, and this one has no byte comparison to offer.

Other classes the gate reports in the same run (an `F1` namesake-type violation on `LiveCaption.swift`, which does not
declare a type of its own name) are outside this test and are counted separately so they cannot turn the baseline red.
