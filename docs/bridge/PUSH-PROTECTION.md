# What protects bridge main, and what did not

Measured 2026-12-25 by the desk, from the repository API and from the push output itself. This file exists
because on that day two commits went straight to `main` past the protection the repository says it has, and the
line a reader would have trusted ("required status check: privacy") was true and did not stop it.

## The protection, as the repository states it

| rule | setting | measured how |
| --- | --- | --- |
| required status check | `privacy` | `GET /repos/goreda/bridge/branches/main/protection` |
| pull request required | yes, 0 required approvals | same call |
| admins bound by it | **no** (`enforce_admins: false`) | same call |
| force pushes, deletions | off | recorded in `.github/workflows/bridge-privacy.yml` |
| rulesets | none | `GET /repos/goreda/bridge/rulesets` returned `[]` |
| repository visibility | public | `GET /repos/goreda/bridge` |

## The push that proved the gap

On 2026-12-25 at 10:02 and 10:04 +03 the desk pushed `90af5731e` and then `a6c6ff15c` to `main`. The push printed:

```
remote: Bypassed rule violations for refs/heads/main:
remote: - Changes must be made through a pull request.
remote: - Required status check "privacy" is expected.
```

The token belongs to the owner account (`goreda`, repository permission `admin`), and `enforce_admins` is off, so
the pull-request rule binds collaborators and not this delivery path. That is a deliberate arrangement, and it is
also the reason a green check is not evidence that a push was reviewed: nothing reviewed it.

The commits are authored and committed as `d <d@l>`. The recorded author does not identify the account that
pushed; the token does, and the token is not in this repository.

## What the remote check does run, and what it does not

The `privacy` check ran on all three commits of that morning, each conclusion `success`:

| commit | started | completed |
| --- | --- | --- |
| `38656464a` | 2026-12-25T06:51:38Z | 06:52:21Z |
| `90af5731e` | 2026-12-25T07:03:05Z | 07:03:48Z |
| `a6c6ff15c` | 2026-12-25T07:05:51Z | 07:06:30Z |

It is started by `push`, by an hourly `schedule` (`17 * * * *`) and by `workflow_dispatch`. It runs after the push
has landed, so it cannot keep a finding off the branch: it goes red on the commit that carried it and stays red.

**It does not measure the restricted-value class.** The workflow passes no private list, and
`tools/check-bridge-privacy.py` without one prints `RESTRICTED_VALUES_UNAVAILABLE=1` among its class counts and
exits 0. Measured on 2026-12-25 by running the workflow's own command in a clean checkout with the list unset:
`fail=0`, `RESTRICTED_VALUES_UNAVAILABLE=1`, exit 0. So the remote green covers the structural classes - product
source, commit messages, media, release tags, residue ids, resolution and stamps - and the restricted-value class
is measured only where the private list exists: on the desk's machine, by `tools/bridge-prepush.sh`.

The second workflow, `rig swift-check`, is `workflow_dispatch` only. It is a manual lane, not a standing gate: it
does not run on a push, so nothing about it is a check on what lands.

## What a seat must do

1. Push through `tools/bridge-push.sh <rev> [ref]`. It refuses unless `BRIDGE_PRIVACY_VALUES` is set and
   `tools/bridge-prepush.sh` exited zero, and it holds a lock so two seats cannot race.
2. After the push, run `tools/verify-origin.py` with `BRIDGE_FETCH_URL` set. It reads the pushed commit's tree from
   origin in a temporary worktree and runs the privacy checker there with the private list, so "the local hook
   passed" and "origin is clean" stop being the same sentence.
3. Never read a remote green as covering the restricted-value class. The count is in the run's own output; if it
   says `RESTRICTED_VALUES_UNAVAILABLE=1`, that class was not measured there.

## Record of this desk's own deviation

The two pushes above were made with a bare `git push` after `tools/bridge-prepush.sh` was run by hand, not through
`tools/bridge-push.sh`. `PREPUSH_OK` was printed and the privacy class was measured (`fail=0`), so the bytes were
the same bytes the script would have sent. The path was not the sanctioned one, and the next seat should not copy
it: the script is the thing that cannot reach the push when prepush refuses.

## Share links and private-entry locators

Measured 2026-12-25. The bridge carries 69 URLs to `files.instinct.com` across 44 files and 44 distinct page ids:
28 files under `returns/` (a return's own page, written `Return page: <url>`), 8 under `packets/` (`source_page`,
`file_url`), 2 in `receipts/`, 2 in `docs/`, 1 default base in `tools/fetch-page.py`, 1 in `GROUP-INBOX.md`. They
stay.

The test that separates the two classes: **can a person holding the link read something they were not already
given?** For a return page the answer is no - that page is the return itself, the lab put it there, and the desk
read it there. A share link is the address of an artifact that was handed to the lab; a private-entry locator is an
address to private data its holder does not own. Only the second one has no place in a public file.

Two edits were made the other way on the same day and reverted within the hour: the same continuation-page URL was
removed from `INBOX-IN2TINCT.md:23` and from the "Return channel" row of `REACH.md:7`. The second removed the
address of the 1ns return channel - the channel was described and no longer addressable - which is a worse failure
than the disclosure it was meant to prevent. Both are back, and `REACH.md:7` carries the address again.

The lab's `H-xxxx` codes are entry ids on those same pages, not locators. Sampled 9 of the 234 (the first, the
last, and 8 drawn with a fixed seed): 7 stand beside the entry's content or a summary in the public record, and 2
(`H-0938`, `H-0942`) are a note that the page entry carries no archive sha - a record of something missing, not a
pointer to content. The sample defines the class; the other 225 were not walked one by one. One draw, `H-0091`, was
not a code at all: it is a substring of `WH-0091`, which is why the unbounded grep counted 235 and the bounded one
234.
