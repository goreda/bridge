# implement-mail-failure-keeps-its-own-answer

Project: middots. Kind: change.
Base: middots 6db9794

The file this card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, 639 lines, cut on the lane snapshot `6db9794`; the patch must apply to exactly
those bytes.

**Who calls this today (rule 172).** `mailAction` is called from the account page's mail buttons (`account.js`); its answer decides the
words the page shows, and `account.js:121` maps any error containing "did not answer" to the page's `down` word. Reachable, so a
product change.

**The ask, from the desk's read of the lane snapshot.**

| what | where |
| --- | --- |
| the parse | `:257` `const body=await r.json();` - no guard |
| the silence line | `:259` `catch { return {ok:false,error:'the sync service did not answer'}; }` |
| the sibling that does it right | `:266` `const body=await r.json().catch(()=>({}));` in `bindEmail` |
| the caller's mapping | `account.js:121` `if (/did not answer/.test(error)) return WORDS.down;` |

A mail service that answers 502 with an HTML page (a gateway error, a rate-limit page, a proxy) makes `r.json()` throw, the `catch`
takes it, and the page is told the service did not answer. The service answered; the page cannot parse what it said. For a wipe or an
email-change mail that is the wrong diagnosis at the moment the owner is waiting for it, and `bindEmail` in the same file already
shows the right shape.

**The inventory this card leaves in the record (fix stays in `mailAction`).** Every unguarded parse and every silence line in the lane
snapshot, by line:

| site | shape | state |
| --- | --- | --- |
| `:229` | `const j=await r.json();` in the config diagnostic | unguarded |
| `:257` | `mailAction` | **fixed by this card** |
| `:279` | `consumeMailLink` | unguarded |
| `:300` | `join` | unguarded |
| `:459` | `pull` | unguarded |
| `:266`, `:355`, `:376`, `:392`, `:498` | `r.json().catch(()=>({}))` | already guarded |
| `:259`, `:270`, `:285`, `:304`, `:319`, `:367`, `:380`, `:414` | a catch that answers "the sync service did not answer" | 8 sites, one per flow |

The other unguarded parses and the other seven silence lines are named here and not touched: each is its own behaviour on its own
flow, and this card's claim stops at `mailAction`'s answer.

**Rule 173 and 174, stated plainly.** The fixture runs the real `mailAction` with `call` standing in for the network and reads the
object the page acts on - `ok`, `error`, `status` - and `files/claim-fields.txt` lists exactly those. What the page then renders from
that object belongs to `account.js` and is named outside this card.

## What the change must do

One behaviour: an answer this page cannot parse keeps the status the service sent, and only a call that never answered is reported as
silence. Six checks measure the patched bytes (two read the source, four run the function) and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` compares each arm's failing set with the set its row names:

| arm | kind | the checks it must fail |
| --- | --- | --- |
| `guard-is-removed` | text | `a-non-json-error-keeps-its-status` |
| `silence-loses-its-status` | payload | `silence-is-still-silence` |

## What it must not break

A successful answer's fields (spread through unchanged), the JSON error path's own message, `bindEmail`, `consumeMailLink`, `join`,
`pull`, and the eight silence lines this card does not touch.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-mail-failure-keeps-its-own-answer.patch`, applicable to the pinned `sync.js`, carrying the
acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
