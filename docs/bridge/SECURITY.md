# Bridge security model

The bridge is public. That is a property, not an accident: a lab with no account can read a packet at a named
commit. The price is that no personal data may travel through it. This file says what may, what may not, and what
stops a push.

### The sandbox turned every hook off, and no seat did it

Measured 2026-12-25 02:22 +03. `git config --show-origin --get core.hooksPath` answered `command line: /dev/null`, while the
clone's own `.git/config` says `core.hooksPath=.git/hooks`. A command-line setting is not a file: it comes from the
environment, and the environment carries

    GIT_CONFIG_PARAMETERS='core.hookspath'='/dev/null' 'core.fsmonitor'='false' 'core.sshcommand'='ssh'

on every git command in this box. No seat set it, no clone file carries it, and it is not a preference anyone expressed:
it is the sandbox. The consequence is what matters. From some point before tonight until 02:22 on 2026-12-25,
`core.hooksPath` was `/dev/null` for every git command run here, so **no push from this clone ran any hook at all** - not the
desk pointer gate, not `tools/bridge-prepush.sh`. Every landing described as gated in that window ran with zero local gates.
What actually ran was the gate a seat chose to call by hand, and nothing enforced that choice.

The fix that works in this box is per command, because the setting arrives per command:

    git -c core.hooksPath=.git/hooks push origin HEAD:main

Proved at 02:22: the chained hook ran on a real push and printed `DESK_CARD_RECORDS_OK`, then
`PREPUSH_REFUSED no changed path: a push that measured nothing has not passed`, and the push was refused - an empty
commit has no changed path, and a gate that refuses to measure nothing is doing its job. Anyone who needs the hook has to
pass it on the command line, and a seat that does not is pushing with the gates off.

#### The push command, and the variables the pre-push gate needs

Because the environment overrides the clone's config on every git command, no clone-level fix survives. The documented
push command is therefore:

    INSTINCT_CLONE=$HOME/work/instinct git -c core.hooksPath=.git/hooks push origin HEAD:main

The pre-push gate reads two variables. One line each, with what happens when it is absent:

| variable | what it is for | when it is absent |
|---|---|---|
| `INSTINCT_CLONE` | a clone of the private instinct repository, so the gate can read `returns/RESTRICTED-VALUES.tsv` and the restricted-value list it refuses on | the gate refuses: `PREPUSH_REFUSED no private restricted-value list given (BRIDGE_PRIVACY_VALUES, or INSTINCT_CLONE holding it)` - a push that cannot be checked is not passed |
| `BRIDGE_PRIVACY_VALUES` | the path to that same list, for a box with no instinct clone | same refusal; either one satisfies the gate |

A refusal for a missing variable is the gate working: it will not certify a tree it could not read. The fix is the
command above, not an unset and not `--no-verify`.

The list is held by the seat that pushes this repository, not by a desk in general, and that is a fact about a box
rather than about a role. Measured on 2026-12-30: the lab card desk holds no copy at all - a filesystem search for
`RESTRICTED-VALUES*` finds nothing there, both variables are unset, and the private repository asks that box for
credentials - and it will not be given one, because the list carries twelve restricted values and a second copy on a
box that does not push is exposure with no gain. So the variable is supplied to the seat that pushes and never
assumed: a desk that prepares a return and a seat that pushes it are two different boxes with two different answers
to this question.

## 1. The bridge carries product material, and no personal data

Product source may stay on the bridge: the owner's 123a decision allows it, and `snapshots/` and `native/` hold it
today. What may not travel is personal data - a real home directory, a media file name, a session id, a user name
or any of the user's own data. A digest is a fact about bytes, not the bytes, and a card carries digests and
numbers, not the owner's records.

## 2. Personal data travels on the private channel

Anything carrying a home path, a user name, a session id, a media name or user data goes as an i2i attachment, or
stays in a private repo. It does not appear in a packet, a card, an inbox line or a return filed to the bridge,
and it does not appear inside a product-source file either: the file may be on the bridge, the user's path in its
comment may not.

## 3. Two gates run before a push

- `tools/check-card-privacy.py` over the packets being placed: one card at a time, `HOME_PATH`, `SESSION_ID`,
  `SESSION_FIELD`, `MEDIA_TAG`, `MEDIA_FILE`. A finding stops the cut.
- `tools/check-bridge-privacy.py` over the tree: every tracked file and every commit message, at git speed. The
  severity depends on the surface, not on the class alone:

  | surface | real home dir | session id | release tag | resolution word, media file name |
  | --- | --- | --- | --- | --- |
  | authored record | FAIL | FAIL | FAIL | WARN |
  | product source | FAIL | FAIL | WARN | WARN |
  | commit message | FAIL | FAIL | WARN | WARN |

  A release tag is the trace of a real media file; a resolution word and a fixture file name are the product's
  own vocabulary and a synthetic name, so they warn and only a person can judge them.

  A home directory is judged by its name: the gate carries the placeholder allowlist (`/Users/builder`, `/Users/x`,
  `/Users/person`, `/Users/runner`, and the rest) and every other name is a `FAIL`. A bare date-time stamp is not a
  session id; only the player/session form blocks, and the anonymised `20260101-000000-0000` passes.

`FAIL` classes stop a push. `WARN` classes are printed and do not: product source is expected on this bridge,
personal data is not.

A message id is a handle, not personal data, and it still does not belong on a public surface: `MESSAGE_ID`
(`peermsg-`, `phonemsg-`, `imsgmsg-`, `agentmsg-`, `wamid.`, `agent-01...`) is a `FAIL` in a current file and a `WARN`
in a commit message, because history is not rewritten (rule 127). A `snapshots/` copy is a byte copy of the commit it
names, so its ids are counted as `RESIDUE_MESSAGE_ID` and never refused - measured 2026-12-20, 211 snapshot files carry
884 such lines with 59 distinct ids, all copies of 50 source files across 13 snapshots; deleting them is the owner's call.

### What protection main actually had

Measured 2026-12-23: main had no branch protection at all for the first 59 days 12 hours of this repository's life.
The repository was created 2026-10-24T19:10:44Z, the measurement was taken at 2026-12-23T07:23Z, and 406 workflow runs
had executed in that window with no required check and no review requirement on any of them.

The privacy check is not new - it ran on every one of those pushes. What did not exist was anything that required it.
A red privacy run was a line in a log that a person could choose to read, not a refusal, and a push that failed it
landed exactly like a push that passed. In one sentence, for whoever reads this next: **the privacy check was advisory
for the entire life of the repository until protection was set on 2026-12-23.**

That is the reason the trigger in `.github/workflows/bridge-privacy.yml` now includes `pull_request`. A required check
that never runs on a pull request stays pending forever and blocks every merge; the trigger had to exist before
protection could require it, not after.

Two things follow, and both are worth knowing before anyone tightens this further. Protection requires the `privacy`
check, a pull request, zero approvals, and has `enforce_admins` off, because the delivery path pushes to main directly
from an agent token. Turning `enforce_admins` on would break that path silently and the symptom would look like a
permissions bug. And protection on a repository where the only workflow is the privacy gate means the gate is the only
thing being required: it reads for personal data, it does not run the structure suites, the vendor manifest check, or a
compile. Requiring a check is not the same as requiring the right checks.

### What protection main actually does, measured 2026-12-25 02:21 +03

The section above says what protection main had. This one says what it does, because the two are not the same and the
difference was measured on a real push tonight. A push of a one-line DISPATCH row printed:

    remote: Bypassed rule violations for refs/heads/main:
    remote: - Changes must be made through a pull request.
    remote: - Required status check "privacy" is expected.

Three facts, in the words they need:

- **bridge main is push-only for our token**: no pull request is required in practice, and the required check `privacy`
  is bypassed on every push.
- **so the privacy workflow is an audit that runs after the fact, not a gate that can stop anything.** It reports; it
  cannot refuse.
- **the only real prevention is the pre-push check, and a hook can be skipped**, so it is prevention by discipline plus
  audit afterwards.

Read `privacy` as an audit wherever it is written, and do not describe it as required. Changing branch protection is an
accounts change on the owner's repository: it is his gate, and no seat asks him for it as part of a landing.

#### Does the pre-push check run for our pushes?

Measured on 2026-12-25 before anything was changed, not assumed. `tools/bridge-prepush.sh` was invoked by
`tools/bridge-push.sh:56` and by nothing else; the clone's `.git/hooks/pre-push` ran a different gate (the desk
`desk:card/<card>` pointer resolver, read from the private repository's main). A push made with a bare `git push`
therefore ran the desk hook and did **not** run `tools/bridge-prepush.sh` - which is how every push that night went out.

The hook is chained now, and it is versioned rather than folklore: `tools/git-hooks/pre-push` runs the desk gate and
then `tools/bridge-prepush.sh`, refusing the push if either refuses, and `tools/install-git-hooks.sh` installs it into a
clone (`--force` to replace a different hook). `tools/bridge-push.sh` stays the documented path.

The hook can still be skipped with `git push --no-verify`, and a push from an API, a web edit or another machine never
runs it at all. So the true sentence is the one to write and the one to say: **two local gates a seat can skip, and an
audit afterwards.** Never "a push is checked".

### A deliberate failure belongs on a branch of its own

The first thing anyone does when proving that protection works is push a change that must be refused. Measured
2026-12-23, and it cost an unrelated pull request its green: a deliberately failing fixture was put on main to prove the
privacy check refuses it, the check refused it correctly, and a second pull request that had nothing to do with it went red
- because main is in every open pull request's merge ref. The merge of main and that branch carried the fixture, the run
read it, and the refusal landed on a change that never contained it. The fixture was then reverted, and the red stayed
attached to the other pull request's history.

So: prove a gate with a branch and a pull request that carry nothing else. Never put a deliberately failing file on main,
and never on a branch anyone else is working from. A refusal is only evidence about the change it is attached to, and a
merge ref is not that change - it is main plus the change, so anything red on main is red on every open pull request until
somebody reverts it and rebuilds every merge ref.

## 4. Masking happens at the source

A gate that finds a private value locates it and never quotes it. The report carries the file, the line, the kind and the
length; the value stays where it was found. This applies to the gate's own diagnostics before it applies to anything else:
`check-card-privacy.py` refused the value it was looking for, in its own output, until 2026-12-23 09:34.

The same rule governs examples. No real branch, sha, run id, receipt path or machine path appears in a public example, ever - including
an example whose whole purpose is to show a measurement, and including one whose verifiability was the reason it was quoted. A real
coordinate in a public page links a product branch to a revision to a claim, and a stranger needs nothing else. Verifiability and public
exposure pull in opposite directions here; in a public document the shape of the line is the thing worth showing, and invented
coordinates that are obviously invented show it without the link. (Added 2026-12-23 after a rule quoted a real branch and revision in a
public clause; the coordinates were replaced with synthetic ones and this line is the checklist entry for the next writer.)

A recorded line is tokenised before it leaves the private box: the path, the session id and the media name become
`<capture-path>`, `<session>` and `<output-path>` there, and the numbers that matter survive. A card that needs a
line carries the synthetic line with the product's field names and the recorded numbers as numbers.

### When a coordinate belongs in a public document

One rule, with two halves that look like opposites until the reader is considered. A public document explains a behaviour, and a
behaviour needs no coordinate: the lesson is complete without one, and a reader who needs the evidence asks for it rather than
looking up a private tree. A document whose subject is a measurement, a command, a transcript or a contract needs the coordinate,
because without it the document stops being evidence and becomes an assertion - an audit without the sha it audited is a claim.

The coordinate goes in when the reader can check it and it carries the claim, and it comes out when the reader can only look up a
private tree.
Invented coordinates settle the case where the two halves meet: they belong only where the document's subject is a format, never
where its subject is an event. A format needs something in the field, so an obviously synthetic value shows the shape without
pointing at anything. An event needs the reader to be able to check what happened, and an invented coordinate there is a claim
nobody can verify, dressed as evidence. Measured 2026-12-23: two documents were wrong on the public bridge and both were prose where the coordinate was
decorative - a DISPATCH status cell carrying a lab's verdict and basis, and a section naming four product commits by sha to explain
an interface problem. The same sweep found seven prose documents and one twenty-two-row measurement table where the coordinate is
the evidence, and those stay: the owner has sanctioned product material on this bridge, and a document whose subject is the product
tree is inside what he allowed.

The sweep's scope, so the next reader knows what was and was not looked at: 279 files under docs/, 173 containing a 7-to-40
character hex string, of which 59 are per-candidate spec files and the rest inventories; the judgement pass covered the 15 prose
files that are neither. Inventories of the bridge's own packets were not judged, by that sanction.

## 5. What a card says about it

A card whose input is synthetic says so in its own text, and its return rule says the real line does not come back
over this bridge. A card that cannot say that does not go out.

## 6. History is not rewritten

Packets already on the bridge keep their text. Where a card carried real bytes, the card was withdrawn and the
withdrawal is recorded in `returns/`, with the reason and the lab's own measurements left in place.

## 7. One system path is allowed, by its whole name

The product's build source names one shared store outside the home directory, the artifact store
`/Users/Shared/gor-artifacts` (`snapshots/bea7bd8d.../archive/gor/build.sh:6061` and `:6764`,
one named path in the delivery repository). It names no person. The gate substitutes that one exact path
before it matches, and the five findings those lines produced pass.

The allowance is the whole path, never the token. The directory name alone is not allowed: allowing it would pass
every path under the shared system directory, and any one of those names can be a person's. Any other directory under the shared
system directory stays `FAIL`, and so does the bare one and a sibling name that merely starts with the same
letters. `/Users/<name>` stays `FAIL` too.

`tools/test-check-bridge-privacy.py` pins both directions: the exact path passes, another name under the same
directory is refused, a longer name that only starts with the allowed path is refused, a real home name is
refused. A gate change lands only with a green selftest and a green tree exit code, read directly.

Two worked examples, both from 2026-12-20. The allowance above was written and its five findings went green, but
the first commit message for that change described the findings in prose and named the bare directory; the commit
gate read the message and stopped it as `commit_HOME_PATH` before it was pushed. The message was amended, not the
rule. Earlier the same night a gate result was read through a pipe, the pipe's exit code stood in for the gate's,
and a red gate was pushed past; the push was not reverted because the finding was not personal data, but the rule
from then on is the exit code read directly, never through a pipe.

## 8. Snapshot residue: measured and documented, not removed

Measured 2026-12-20 10:30 on this tree: 209 files across 13 snapshot directories carry 56 distinct internal ids over
53 distinct inner paths - the same source file repeats once per snapshot - of which 3 are a snapshot's own note or
manifest and 118 carry the id inside a source comment. They stay. A snapshot is the byte copy of the commit it names;
changing a byte inside it would end that claim, and a provenance record that has been edited is worth less than one
that says where its residue is. New ids are kept out at cut time by rule 127, and this paragraph is the record.

How those numbers were counted, so they can be recounted: `git grep -I -E` over the tree at 4dab182a with the patterns
`peermsg-`, `phonemsg-`, `imsgmsg-`, `agentmsg-`, `wamid.`, `agent-01[0-9A-Z]{20,}` and `\+90[0-9]{9,}`; files counted
once each, grouped by their first two path segments; a file counts as carrying the id in a comment when its first line
matching a pattern starts with `//`, `#`, `/*` or `*`. A different threshold gives a different number, which is why the
method is written beside it.

**Decision, 2026-12-20 12:52.** This residue stays, and the question of how it would be cleaned is not put to the owner. The
desk decides hygiene questions and answers them on the bridge; a lab may report a finding and may not pose an implementation
choice. The class is closed with a measurement rather than an absence:
`packets/dia-20261220-1253/identifier-is-a-locator` lists every surface that takes a message identifier - the gate (matches
and refuses, no lookup), the two approved fixtures, the bridge's own code (none reads messages, none fetches by id, none
calls the tool surface), and the tool surface itself (message actions are send, edit and delete behind a connected account;
none returns a message by identifier). No path the desk can see accepts an identifier as sufficient authority. The i2i
transport is outside the bridge and is named as the boundary of that claim.
