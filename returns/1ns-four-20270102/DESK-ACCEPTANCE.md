# Desk acceptance - the four 21 Dec returns

Desk measurement, 2027-01-02 between 03:58 and 04:00 +03, on the four `tar.gz` files main passed at 03:58.
Nothing here was relayed: every number below is a value this desk measured on the bytes it held, except where the
line says `declared`.

## What was measured on all four

- `git apply --check` and `git apply` of the return's patch against the exact raw export of the vendored base
  `052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd` (the file the card pins): exit 0 for all four.
- The sha256 of the file the patch produced, compared with the sha256 the return's own `verification.txt` names as
  its tested replay: equal for all four.
- `sha256sum -c SHA256SUMS` inside each return: every entry OK, no extra file.
- `bash run.sh` in a packet rebuilt from the bridge tree, with the fixture bytes restored as described below.

The desk did **not** build or run the product: there is no Swift toolchain in this box. The lab's own Linux Swift
6.0.3 runs are the return's claim, and this desk repeats them only as the return states them.

## implement-late-handoff-is-a-recorded-violation

| field | value |
| --- | --- |
| return file | `02-implement-late-handoff-is-a-recorded-violation-1304-return.tar-382fe3ac.gz`, 5.671 B |
| return sha256 (measured) | `bd59ca34184ff127eb68e539b11d5316180c6d17ab83439150f2aa1e5f304f86` |
| patch | 1.206 B, sha256 `d8318a23991090e31e945efc8c401b21c232888f12f00ee6dbca188db095fd75` (matches `verification.txt`) |
| base export sha256 (measured) | `189a8b7dc53029717fa6b9787a9d9cb11b06f3ea7801c759a7bc60fa39682d82` |
| replay sha256 (measured) | `e73db55b2836ba55b6dbcbb3a041dc822deb8eae50aa32b02d5c1f4f7ad8750b` (equals the declared tested replay) |
| `SHA256SUMS` | 16 entries, all OK |
| `run.sh` | baseline 4 checks, 0 fail; `fixed` 6 checks green; `handoff-not-counted` 5/6, red only on `handoff-still-advances-from-allocated`; `handoff-wrong-value` 5/6, red only on `handoff-carries-the-handle` |
| acceptance line | met: four checks on the baseline, six on the candidate, one green fixture, both red arms isolated to their own check |
| not run | product/module build, runtime, display (no Swift toolchain here) |

## implement-impossible-headroom-is-not-published

| field | value |
| --- | --- |
| return file | `03-implement-impossible-headroom-is-not-published-1318-return.tar-4e6774e1.gz`, 5.482 B |
| return sha256 (measured) | `d755babf88f780665f90749cdf0fa33e0a998452ea42b23bfe5a928fd9083943` |
| patch | 2.007 B, sha256 `d6a9aeeb4c93a3891af0dc246d8ef726e0c40fbea1174b84ea6d1bd2ec112e86` (matches `verification.txt`) |
| base export sha256 (measured) | `252cc8a437f3aaa8681c842b8df5b47dd34a18d4f4b9ac9ea889ff2f989af6c3` |
| replay sha256 (measured) | `5e042bebfbea70ea124f7b91464b45736fb8ba6e27c367f7175e63bb127aa665` (equals the declared tested replay) |
| `SHA256SUMS` | 15 entries, all OK |
| `run.sh` | baseline 4 checks, 0 fail; `fixed` 6 checks green; `refusal-never-returned` 5/6, red only on `the-guard-is-the-same-one`; `refusal-wrong-value` 5/6, red only on `refusal-carries-the-headroom` |
| acceptance line | met, same shape as above |
| not run | caller audit, product/module build, runtime, display |

## implement-cadence-window-is-one-clock

| field | value |
| --- | --- |
| return file | `00-implement-cadence-window-is-one-clock-1352-return.tar-d6c274d1.gz`, 5.869 B |
| return sha256 (measured) | `372c292b4cb7195f348fa1deecee28a02a3b8c5ee2f2a28942f81b0b4ba483b9` |
| patch | 2.184 B, sha256 `d9176ebc100152c9c19ccef2fcc7bb9408c84364d9311aed925a785e8be77e2a` (matches) |
| base export sha256 (measured) | `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561` |
| replay sha256 (measured) | `eaece64cf97f9793d10cc199cbab2537391e09e6eb8f017770ef52d3c38f80d2` (equals the declared tested replay) |
| `SHA256SUMS` | 15 entries, all OK |
| `run.sh` | baseline 4 checks, 0 fail; `fixed` 6 checks green; `keeps-everything` 5/6, red only on `expiry-filters-on-the-completion-clock`; `stamps-a-literal` 5/6, red only on `each-delta-carries-its-completion` |
| acceptance line | met, same shape as the two above |
| not run | product build, runtime, display |

## implement-work-line-counts-its-own-samples

| field | value |
| --- | --- |
| return file | `01-implement-work-line-counts-its-own-samples-1353-return.tar-8259fdc2.gz`, 4.766 B |
| return sha256 (measured) | `0c5466afdada0b0b7f575a6e623330b75a2289c7545506b0a1c63f590b82a303` |
| patch | 864 B, sha256 `d83adb78f351771d3c4f3503a5d284223ab87055bd567814da18c1ad36b6a21e` (matches) |
| base export sha256 (measured) | `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561` |
| replay sha256 (measured) | `e5acbd108f702e92f5cb16cf9b24b6c7c906bded1bdacca89e2c6eb06ff9efb9` (equals the declared tested replay, and equals the card's declared `fixture/fixed` bytes) |
| `SHA256SUMS` | 15 entries, all OK |
| `run.sh` | baseline 4 checks, 0 fail; `fixed` 6 checks green; `both-lines-share-a-count` 5/6, red only on `interval-line-keeps-its-own-count`; `work-count-is-a-literal` 5/6, red only on `work-line-prints-its-own-count` |
| acceptance line | met, same shape as the two above |
| not run | product build, runtime, display |

## The five fixture files the bridge no longer carries - and how they came back

Removed from the bridge by the privacy commits `071748820` (2026-12-25 09:35) and `cb10ff48a`. The desk asked for
them by full sha256, and the lab returned the five originals in the same night: no re-run, no re-production, no
re-packaging. Every sha256 below was measured on the file the desk received, and every one equals the value the
card's `MANIFEST.tsv` declares - so the manifest was right about bytes it no longer carried.

    files/fixture/fixed/FrameCadence.swift	6760	1697e8cb833339c00f21b2f5724a0b71896c7930f4d5e2368a8c54757505abf5
    files/fixture/keeps-everything/FrameCadence.swift	6755	b7450001b00b0fbab835ca62898b1e4b296943b5fb5f8fef1a216a182cb4d996
    files/fixture/stamps-a-literal/FrameCadence.swift	6752	ef158038dbc11e023d5f3f8840c391c4365c568b7aa20a6b0e5606051784e243
    files/fixture/both-lines-share-a-count/FrameCadence.swift	6291	6ae6838b7cf2c0b6e24e20bcba32e7396824083562e48dbfe9dac15fce8139d4
    files/fixture/work-count-is-a-literal/FrameCadence.swift	6263	f9b8f0cab04eef0b16006b83036e35da342a552009fac68b1753d590a49e35aa

Eight further removed fixture files were restored byte-identically from a pre-privacy packet copy the desk still
held, which is how the two cards above ran whole before the five arrived.

## A rule this night paid for

A patch output is not a substitute for a missing fixture. In three of these four cards the patch output and the
card's `fixture/fixed` are different artefacts with different sizes, and only in
`implement-work-line-counts-its-own-samples` are they the same bytes. A packet's arm is the bytes the packet
declares, at the sha256 the packet declares; when those bytes are gone, the arm is `NOT_RUN` and the fix is to
fetch the bytes, never to put a nearby file in their place.

## The rows whose landing_state was cleared, 2027-01-02 04:06 +0300

`landing_state` is a state, not a target (`docs/DISPATCH-COLUMNS.md:352`): `landed-main` means the commit exists and
`origin/main` carries it. Twenty-two rows carried a state with an empty `landing_commit`, which asserts something
nobody named. The product scan of 2027-01-02 04:06 +03 (gorav, middots and instinct at their `origin/main`, run by
the croupier because this desk holds no product clone) reported `landed_main=0`: no commit whose SUBJECT names one
of these cards exists on any of the three mains. Eight cards are named in a commit BODY - four of them are
tonight's returns - and a mention is not a landing, so those cells stay empty too.

Every cell below is empty now, and the reason for each is one sentence: no commit subject names the card.

| card | state it carried |
| --- | --- |
| `gor-installed-version-record` | `landed-branch` |
| `gor-import-gate-scope` | `landed-branch` |
| `gor-vendor-pack-line` | `landed-branch` |
| `f2-plain-tests-component` | `landed-branch` |
| `drop-discards-a-rejected-font` | `landed-main` |
| `fence-refusal-aborts` | `landed-main` |
| `wipe-loop-aborts-on-throw` | `landed-main` |
| `custody-read-fails-as-nothing-held` | `landed-main` |
| `hls-vod-cleanup-swallowed` | `landed-main` |
| `mail-action-loses-the-server-answer` | `landed-main` |
| `mailing-default-switches-on-storage-failure` | `landed-main` |
| `align-the-conflict-banner-token` | `landed-main` |
| `count-unread-custody-entries` | `landed-main` |
| `keep-the-mail-status` | `landed-main` |
| `implement-recoverable-fence-refusal` | `landed-main` |
| `implement-custody-unread-report` | `landed-main` |
| `implement-scope-hash-failure-is-not-a-null-scope` | `landed-main` |
| `implement-late-handoff-is-a-recorded-violation` | `landed-main` |
| `implement-impossible-headroom-is-not-published` | `landed-main` |
| `implement-cadence-window-is-one-clock` | `landed-main` |
| `implement-work-line-counts-its-own-samples` | `landed-main` |
| `implement-expire-trims-the-cadence-samples` | `landed-main` |

> **Correction, 2027-01-02 06:52 +03 - this table predates the `f2a104a87` reading.** It was written before the gor lane
> measured the delivery tree, and it says `landed-main` for four cards that the section below, twelve lines down, shows
> are already present. The four are `implement-late-handoff-is-a-recorded-violation`,
> `implement-impossible-headroom-is-not-published`, `implement-cadence-window-is-one-clock` and
> `implement-work-line-counts-its-own-samples`; their dispatch rows carry `already-present-in-delivery-tree` and
> `landing_verified=not-applicable`, and the truth is the section below, not this column. Nothing in the table is
> deleted: a reader who stops here has to see that it is stale before believing it.

## Two of the four are already in the delivery tree

Measured by the gor lane at `f2a104a87` (2027-01-02 04:12 +03), and the same positions appear in the tree this desk
holds, whose git identity the desk cannot read:

- `implement-late-handoff-is-a-recorded-violation`: `NativeProbe.swift:76` declares `lateHandoffList`, and the
  `handedToPresenter` else-branch at `:90-94` increments `violationCount` and `violationsBySession` and appends under
  the 64 cap - the return's second hunk, already present.
- `implement-impossible-headroom-is-not-published`: `HDRSurfaceState.swift:193` declares
  `case impossibleHeadroom(revision:headroom:)`, and the publish gate at `:229-231` refuses an `edrActive` headroom
  that is not finite and greater than 1.0 - the return's hunk, already present.

Neither return applies to that tree: its preview blobs (`c67937a`, `ad605c0`) do not exist in it, because the
return's base `052d96f6f` is a different tree and is behind the delivery tree. So for these two cards the word is
`already-present-in-delivery-tree`, with the file:line above and the return's sha256, and there is no landing.

**The return's base is behind the delivery tree, and the behaviour the return adds is already there; a landing
would be a re-application, not a landing.**

## A rule this makes the third time tonight
Before a card is written `pending-landing`, the delivery tree is read for the behaviour the card claims. If it is
there, the card is `already-present-in-delivery-tree` with file:line evidence, not a queue entry. Three cards
tonight were "waiting for a landing that was already in the tree", which is why this is a rule and not a note.
