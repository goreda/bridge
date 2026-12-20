# identifier-is-a-locator

Project: bridge. Kind: measure.

One claim: no code path the desk can see accepts a bare message identifier as sufficient authority to return a message. The
claim is negative, so the artifact is the list of places searched and what each one requires.

## Every surface that takes a message identifier

| surface | what it does | what it requires |
| --- | --- | --- |
| `tools/check-bridge-privacy.py` (read from the tree, not copied into this packet - a copy trips the gate on its own pattern) | matches the identifier pattern, prints the line, refuses a current file | nothing else: there is no lookup to authorise |
| `tools/tests/bridge-privacy/dirty/docs/message-id.md` | a fixture that must be refused | nothing, it is test text |
| `tools/tests/bridge-privacy/fixtures/snapshot-note.md` | an approved fixture read by the residue test | nothing |
| bridge code reading messages | no `.py` or `.sh` in the bridge references `phone_messages`, `agent_peer` or the observation store | - |
| bridge fetch-by-id code | no `get_message`, `fetch_message` or `message_by_id` anywhere | - |
| bridge scripts calling the tool surface | no `.py` or `.sh` shells out to it | - |
| the tool surface's message actions | send, edit and delete on a connected account | a connected account; each reports "not connected" without one, and none of them returns a message by id |
| the i2i transport | not present in the bridge | outside what the desk can inspect |

Outside the snapshots the pattern appears in exactly two files, and both are approved fixtures in the gate's own test tree.

## What the gate does with one

Three strengths, each in its own line of code: a current non-snapshot file carrying an identifier FAILS and the run exits 1;
an identifier in a commit message is a warning and does not fail the run; a snapshot hit is counted as `RESIDUE_MESSAGE_ID`
and is never a refusal. The self-run in this packet reports `fail=0` over 32,132 files.

## The boundary of the claim

The i2i transport is not in the bridge. Nothing here measures what the platform does with an identifier, and the claim says
so instead of implying it. What the desk can see - the bridge's code, its gate, its fixtures, and the tool surface's action
list - contains no path that turns an identifier into a message.

## Rule numbering, and the guard that keeps it unique

This rule is **134**. 133 belongs to the part-text-strict-header card, which wrote it as the decision that the header rule
runs in `--changed-files` mode; two rules sharing a number would leave the number identifying nothing.

`tools/check-rule-numbers.py` reads every `## <n>. <title>` heading and refuses a duplicate with both titles and the line of
the first one. It found a pre-existing collision on the tree: rule **9** names two different rules (line 61 and line 65). That
is recorded as residue in `docs/bridge/RULE-NUMBER-KNOWN.txt` rather than renumbered, because a rule number is how earlier
cards cite a decision and renumbering one would break every citation of it. The guard fails on a new duplicate and passes
over the recorded one - the same ratchet the structure gate uses.

## Why this is the right shape for the rule

The rule now says the residue is decided at the desk and the class is closed with a measurement rather than an absence. An
absence would have been "no evidence it grants access"; this is a list of every place that could have granted it, with what
each requires, and one place named as outside the desk's view.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
