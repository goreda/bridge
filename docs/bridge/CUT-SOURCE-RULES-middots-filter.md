# The middots filter: seven categories, their reasons, and every borderline file decided

Base ref `3c2f2f1e2baad3a690487ca78fee95b38677385d` (middots `main`), tree 44,326 tracked files.
Result: 809 files kept. Every exclusion below names the category that removed it, so the count can be re-derived
from the ref by anyone holding it.

The rule this file exists for: **a filter is a set of named categories, each with a reason, and a file on the
borderline is decided by name with its own reason, not by a regex.** A count on its own is not the rule; the
categories are. A sanity band on the count is a check on the categories, not a target to hit.

## The seven categories

| # | Category | Why it goes | Excluded |
|---|---|---|---|
| 1 | `dist/` build output | generated at build time from source that is in the package | counted, not shipped |
| 2 | `release-receipts/` | verification records produced at cut time, not source - same class as `dist/` | 98 files |
| 3 | dated release-cut directories (`YYYYMMDD-*`) | a cut of the tree, not the tree | counted, not shipped |
| 4 | fonts and media (woff/ttf/otf/png/jpg/gif/webp/mp4/mov/mp3/wav/ico) | binary payload with no readable content; the package is read, not run | counted, not shipped |
| 5 | `node_modules/` except `package.json` / `package-lock.json` | vendor code the lab re-installs from the lockfile; the lockfile is what identifies it | counted, not shipped |
| 6 | `*.log`, `*.trace` | run output | counted, not shipped |
| 7 | real deliverable email addresses | see below | 3 files |

`release-receipts/` was a decision, not a mechanical match: it appeared in this tree as a new directory (+98 files
against the previous ref) and the question was whether it is a record the card must read or output of the cut. It is
output of the cut. Owner decision, 2026-12-26: outside, as category 2, no new category opened for it.

## Category 7, decided file by file

The scan is a pattern over the kept set, and the pattern's job is to surface candidates, not to decide them. Three
classes came out of it and each was decided on what the file does:

- **Excluded, the owner's personal address.** `docs/capture-chip-and-mailing-2026-12-11.md` and
  `docs/transcribe-admin-build-spec-v3.7.md` carry the owner's own personal mailbox. A lab does not need the
  owner's address to read a spec, and an address that reaches a lab cannot be recalled.
- **Excluded, a real deliverable address typed into a test.** `service/docs/magic-link-preparation-status.md` and
  `test/sync-mail-sent.test.mjs` carry a real personal mailbox of a person, typed as form input. The test's subject
  is the panel's confirmation text; a sanitized variant of that one file is the right substitute if the lab needs
  the test. Named here so the gap is visible rather than silent.
- **Kept, the product's own role mailbox.** Seven files (`mailing-render.js`, `tools/mail-identity.mjs`,
  `service/src/mail-flows-probe.mjs`, `service/tools/mail-flows-probe.expected`, two tests, one more test) carry the
  product's own sending identity on its own domain. That is the shipped behaviour of the mail feature, not a
  person's address: removing it would remove the subject of the file. Reason recorded here so the decision is not
  re-litigated by pattern next time.

Fixture addresses on `.test` / `.invalid` / `example.*` are kept: an address that cannot receive mail is not a
deliverable address, and the fixtures are the tests.

## The ten borderline `.md` / `.txt` files, each decided

These ten were surfaced by searching the kept set for other projects' names. The category is "a document whose
subject is another project". Applied literally it excludes none of them, and that is the decision:

| File | Subject, read from its own heading | Decision |
|---|---|---|
| `MERGE-NOTES.md` | the transcribe-admin merge in this repo | keep - other names appear in passing |
| `docs/transcribe-admin-build-spec-v3.7.md` | this repo's admin build spec | excluded by category 7 (owner's personal address) |
| `release-manifests/CUT-PINS.txt` | this repo's published manifest pins | keep - this repo's own record |
| `service/E2E-FIXTURE-CONTRACT.md` | this repo's mail fixture contract | keep |
| `service/docs/atomic-write-paths.md` | this repo's write-path inventory from source | keep |
| `service/docs/instinct-bridge.md` | this repo's admin button named `instinct` | keep - the subject is this repo's own UI |
| `staging/readback-route-r4/NOTE.md` | this repo's staging route | keep |
| `staging/readback-route-r5r1/NOTE.md` | this repo's staging route r5r1 | keep |
| `staging/readback-route-r5r1/README.md` | this repo's staging engine readback | keep |
| `transcribe/identity-proposal/WRITER-INVENTORY-2026-12-11.md` | this repo's writers into account storage | keep |

A name in a body is not a subject. Excluding these would have been the category applied by pattern instead of by
reading, which is the failure the rule is written against.

## The other scan, and what it found

- Absolute owner paths: one hit, `test/browser.mjs`, and it is a default value (`process.env.EDITOR_ROOT ||
  '<path>/editor'`), not a recorded owner path. Kept.
- Identity strings, keys, tokens: no hit in the kept set.

## What a re-derivation looks like

    git -C <middots> ls-tree -r --name-only 3c2f2f1e2b | wc -l     # 44326
    # apply categories 1-7 as written above; the kept set is 809 files
    # the archive carries a manifest of path, bytes and sha256 for every one of them

The package's own evidence: `admin.js` inside the archive is 79,403 bytes, sha256 `62385e11...43b95`, which is the
byte-for-byte copy of the same path at the base ref. That is the check that the archive carries the tree it claims,
and it is the only line in this file that a reader can verify without holding the archive.

## The band, and what it was for

The desk was given a sanity band of 700-730 files and told that a result outside it means a category was applied
wrong or a rule is missing. First ref measured (`92beefc8`) kept 723; this ref kept 911 before categories 2 and 7
were decided, and 809 after. The band fired, the categories were re-read one by one, and the difference turned out
to be the tree growing, not a category failing: `release-receipts/` +98 (a directory that did not exist at the
previous ref), `service/` +50, `release-manifests/` +23, `test/` +6, `tools/` +5, `tests/` +2, root +4. A band that
fires and is then explained by the tree is a band that worked. It is not a number to reproduce.

## The single pattern list, and where it runs (2026-12-26, main's rule)

This package was declared clean on its first cut and was not. The scan that cleared it looked for personal addresses and
keys, and did not look for message identifiers at all: three record files went out carrying the owner's message ids, and a
second pass with the widened list found seven more files carrying the same class of value (message ids whose body encodes
the owner's phone number, and the phone number itself, in four code and test files).

The rule, from this cut forward and for every archive whatever its source: **one list, every member, no exceptions for
files that are records rather than source.**

    msgid            phonemsg-  wamid.  peermsg-  agentmsg-  imsgmsg-  wareact-  phonereact-
    personal address any mailbox on a deliverable domain (not .test / .invalid / example.*)
    key / token      private key blocks, and the usual provider prefixes
    absolute owner path   /Users/<name>/  /home/<name>/

Every one of those patterns runs over **every member of the archive**, not over source files only. A record file is not
exempt: `RETENTION.tsv` and an approvals `.json` carried ids precisely because they are records.

The scan is a candidate finder, not a verdict: a fake id is well-formed on purpose - the same prefix followed by an opaque
body that was never real - and must be reported as a shape example, kept and counted separately. This file names the shapes
in words and carries no example of one, because a doc that spells a fake id out is refused by the same gate that refuses a
real one, and that refusal is correct. A hit list that mixes real
ids with fixtures produces a number nobody can act on.

### How the identity was removed, and why two placeholders

- In prose and record files, the id became the phrase `owner message, id withheld`: the sentence keeps its meaning, the
  identity is gone. Three files.
- In code and tests, the real id was replaced by a well-formed fake of the same shape (prefix, then a body that says it is a
  test value) and the owner's phone by a number in an unassigned range. A phrase with spaces inside a message-id
  string would break the parsing the test exists to check; a same-shape fake keeps the test meaningful and carries nothing.
- Ten files differ from the base ref for this reason and only this reason. The archive is therefore **the base tree plus
  ten placeholder substitutions**, and the manifest records the substituted bytes. It is not byte-identical to the ref, and
  saying "the archive is the ref" would be false.

### The leak is still in the repo

The substitutions were made in the cut, not in the source: the middots tree at the base ref still carries the owner's
message ids, his phone number hardcoded as the retention owner handle, and the ids inside test fixtures. A later cut from
that tree will leak again unless the owner's seat fixes the tree. The honest fix at the source is a config value for the
owner handle and fixture ids that were never real; that change is not this desk's to make.
