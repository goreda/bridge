# implement-mail-failure-keeps-its-own-answer

Project: middots. Kind: change.
Base: middots 6db9794

The file this card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, 639 lines, cut on the lane snapshot `6db9794`; the patch must apply to exactly
those bytes. This is recut 3: recut 1 turned a broken 2xx into a fake success, and recut 2 still accepted a JSON array as a record.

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

A mail service that answers 502 with an HTML page makes `r.json()` throw, the `catch` takes it, and the page is told the service did
not answer. The service answered; the page could not parse what it said.

**The rule this card implements, in one sentence.** Every failure keeps the status the service sent - a 2xx included - and a body this
page cannot parse, or a shape that is not a plain object (null, an array, a scalar), is a failure; a parsed plain object on an ok
answer is a success that publishes its own fields and no HTTP status; a service error message is passed through; only a `call` that
never answered is silence.

**The eight shapes the checker runs, one by one.** These are the shapes the mail service can actually return, not the ones the fix was
written from:

| shape | what the page must get |
| --- | --- |
| 502 + non-JSON body | `ok:false`, `status:502`, the message names 502 |
| 400 + JSON object with `error` | `ok:false`, `error` is the service's own message, `status:400` |
| 500 + JSON `null` | `ok:false`, `status:500`, the message names 500 |
| 200 + non-JSON body | `ok:false`, `status:200` - never a success |
| 200 + JSON `null` | `ok:false`, `status:200` - never a success |
| 200 + JSON array | `ok:false`, `status:200` - never a success |
| 200 + JSON object | `ok:true` with the object's fields |
| `call` throws | `ok:false`, `status:0`, the silence line |

**The inventory this card leaves in the record (fix stays in `mailAction`).** Unguarded parses at `:229`, `:257` (fixed here), `:279`,
`:300`, `:459`; guarded ones at `:266`, `:355`, `:376`, `:392`, `:498`; silence lines at `:259`, `:270`, `:285`, `:304`, `:319`,
`:367`, `:380`, `:414`. The other sites are named and not touched.

**Rule 173 and 174, stated plainly.** The fixture runs the real `mailAction` with `call` standing in for the network and reads the
object the page acts on - `ok`, `error`, `status` - and `files/claim-fields.txt` lists exactly those. What the page renders from that
object belongs to `account.js` and is named outside this card.

## What the change must do

One behaviour: the answer decides, every failure keeps its status, and only a plain object on an ok answer is a success. Ten checks
measure the patched bytes (two read the source, eight run the function - one per shape) and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` compares each arm's failing set with the set its row names:

| arm | kind | the checks it must fail |
| --- | --- | --- |
| `array-is-a-success` | payload | `a-array-success-is-not-a-success` |
| `null-body-is-a-success` | payload | `a-null-success-body-is-not-a-success` |

## What it must not break

A successful answer's fields, the JSON error path's own message, `bindEmail`, `consumeMailLink`, `join`, `pull`, and the eight silence
lines this card does not touch.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-mail-failure-keeps-its-own-answer.patch`, applicable to the pinned `sync.js`, carrying the
acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
