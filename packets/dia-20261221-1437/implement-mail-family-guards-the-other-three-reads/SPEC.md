# implement-mail-family-guards-the-other-three-reads

Project: middots. Kind: change.
Base: middots 6db9794

The file this card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, 639 lines, cut on the lane snapshot `6db9794`; the patch must apply to exactly those bytes. This is the card after 1412: 1412 fixed `mailAction`'s own read at `:257` and left the rest of the mail family alone.

**Who calls this today (rule 172).** The three functions are reached from the account page: `mailAction` and `consumeMailLink` from the mail buttons and the mail link, `join` from the join form, and `authMode` from `join` itself (`sync.js:293`, `const capability=await authMode(mine);`). Reachable, so a product change.

**The ask, from the desk's read of the lane snapshot.**

| what | where | what it does today |
| --- | --- | --- |
| the config read's shape | `:229` `try { const j=await r.json(); ... return j; }` | parse guarded, shape not: a 200 whose body is `null` or an array is handed back as the config |
| the consume read's parse | `:279` `const body=await r.json();` | no guard: a non-JSON answer throws into the silence line and the status is lost |
| the join read's shape | `:300` `j = await r.json();` | parse guarded, shape not: a `null` body throws on `j.exists`, an array body falls through the 404/429 branches |
| `:257` in `mailAction` | - | already fixed by 1412; this card does not touch it |
| `:459` in `pull()` | `:458-:464` guard, `:465-:466` shape check | already correct: the parse is guarded, the body's `rev`/`state` are validated, and `pull()` answers `null` for every failure by design, so it has no status to publish. 1412's inventory listed it as unguarded; reading the site, it is not. This card leaves it alone. |

**The rule this card implements, in one sentence.** At these three reads, every failure keeps the status the service sent - a 2xx included - and a body that is not a plain object (null, an array, a scalar) is a failure; a plain object on an ok answer is the record the caller asked for; a service error message is passed through with its status; only a `call` that never answered is silence, and silence carries 0.

**The shapes each read can return, one by one.** These are the shapes the mail service can actually return, not the ones the fix was written from:

| site | shape | what the caller must get |
| --- | --- | --- |
| `authMode` | 502 + non-JSON body | `unavailable:true`, `status:502` |
| `authMode` | 200 + JSON `null` | `unavailable:true`, `status:200` |
| `authMode` | 200 + JSON array | `unavailable:true`, `status:200` |
| `authMode` | 200 + JSON object | the object itself |
| `authMode` | `call` throws | `unavailable:true`, `status:0` |
| `consumeMailLink` | 502 + non-JSON body | `ok:false`, `status:502` |
| `consumeMailLink` | 200 + non-JSON body | `ok:false`, `status:200` - never a success |
| `consumeMailLink` | 200 + JSON `null` | `ok:false`, `status:200` |
| `consumeMailLink` | 200 + JSON array | `ok:false`, `status:200` |
| `consumeMailLink` | 200 + JSON object with a grant | `ok:true`, `grant:true` |
| `consumeMailLink` | `call` throws | `ok:false`, `status:0`, the silence line |
| `join` | 502 + non-JSON body | `ok:false`, `status:502` |
| `join` | 200 + JSON `null` | `ok:false`, `status:200` |
| `join` | 200 + JSON array | `ok:false`, `status:200` |
| `join` | 400 + JSON `{error}` | `ok:false`, the service's own message, `status:400` |
| `join` | 404 + `{exists:false}` | `ok:false`, `unknown:true`, `error:'new code'` - unchanged |
| `join` | 429 + `{retryInSeconds}` | `ok:false`, `error:'wait 10 min'` - unchanged |
| `join` | `call` throws | `ok:false`, `status:0`, the silence line |

**The inventory this card leaves in the record.** Unguarded or shape-blind reads after this card: none in the mail family this card names. Guarded ones this card does not touch: `:266` `bindEmail`, `:355`, `:376`, `:392`, `:498`, and `pull()`'s own at `:458`. Silence lines this card does not touch: `:270`, `:285`, `:304`, `:319`, `:367`, `:380`, `:414`.

**Rule 173 and 174, stated plainly.** The fixture runs the real `authMode`, `consumeMailLink` and `join` with `call` standing in for the network and reads the object the page acts on - `ok`, `error`, `status`, `unavailable`, `unknown` - and `files/claim-fields.txt` lists exactly those. What the page renders from those objects belongs to `account.js` and is named outside this card.

## What the change must do

One behaviour at three reads: the answer decides, every failure keeps its status, only a plain object on an ok answer is a record, and only a call that never answered is silence. 21 checks measure the patched bytes (three read the source, eighteen run the functions - one per shape) and 4 the pinned baseline, where they must confirm the defect is there.

**The red arms, and what each is evidence of.** `run.sh` compares each arm's failing set with the set its row names:

| arm | kind | the checks it must fail |
| --- | --- | --- |
| `config-trusts-any-shape` | payload | `the-config-read-checks-the-shape`, `a-null-config-is-unavailable`, `an-array-config-is-unavailable` |
| `consume-parse-is-unguarded` | payload | `the-consume-read-checks-the-shape`, `a-non-json-consume-keeps-its-status`, `a-200-non-json-consume-is-not-a-success`, `a-null-consume-body-is-not-a-success`, `an-array-consume-body-is-not-a-success` |
| `join-drops-the-status` | payload | `a-non-json-join-keeps-its-status`, `a-null-join-body-keeps-its-status`, `an-array-join-body-keeps-its-status` |

## What it must not break

`mailAction` (1412's fixed bytes are untouched), `bindEmail`, `join`'s 404 and 429 answers, a successful consume that carries a grant, a plain config object, and the silence lines this card does not touch.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-mail-family-guards-the-other-three-reads.patch`, applicable to the pinned `sync.js`, carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
