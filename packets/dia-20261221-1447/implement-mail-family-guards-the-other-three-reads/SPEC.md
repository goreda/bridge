# implement-mail-family-guards-the-other-three-reads

Project: middots. Kind: change.
Base: middots 6db9794

The file this card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, 639 lines, cut on the lane snapshot `6db9794`; the patch must apply to exactly those bytes. This is the card after 1412: 1412 fixed `mailAction`'s own read at `:257` and left the rest of the mail family alone.

**Recut 2, from the reviewer's three findings.** (1) The three reads are not independent in the real path: `join` calls `authMode`, and the old early return `if(capability.unavailable)return {ok:false,error:"the sync service did not answer"};` collapsed every config refusal - a 400 with a service message, a broken 200/502 body - back into a status-less did-not-answer. A standalone `authMode` check could not see it. The early return stays and still sends no `/join` request; what crosses it now is the status and the real-error distinction, and the checks run through `join`'s own answer. (2) `consumeMailLink` answered a non-ok plain object with no `body.error` with `error: undefined`; it now names the status (`error 400`), and the two shapes are measured as separate rows. (3) The summary sentence below pointed at "every failure" while its own table showed the 404 and 429 exceptions; it now points at them.

**Recut 1, from the reviewer's six findings.** (1) The parse failure at `join` kept the silence line - the message and the status are now both asserted, and the silence line is compared. (2) `every failure keeps the status` contradicted the 404 and 429 answers - those two are named as deliberate status-less exceptions. (3) `authMode`'s non-ok answer dropped the service's message - it now carries it, measured. (4) `join` had no success case - one is added. (5) 1412's replay is named as separate evidence. (6) The fail sets are written as numbers, in the same words as `files/arms.tsv`.

**Who calls this today (rule 172).** The three functions are reached from the account page: `mailAction` and `consumeMailLink` from the mail buttons and the mail link, `join` from the join form, and `authMode` from `join` itself (`sync.js:293`, `const capability=await authMode(mine);`). Reachable, so a product change.

**The ask, from the desk's read of the lane snapshot.**

| what | where | what it does today |
| --- | --- | --- |
| the caller that collapses the leaf | `:294` `if(capability.unavailable)return {ok:false,error:"the sync service did not answer"};` | a correctly classified config refusal reaches the join reader as a status-less did-not-answer |
| the config read's shape | `:229` `try { const j=await r.json(); ... return j; }` | parse guarded, shape not: a 200 whose body is `null` or an array is handed back as the config; a non-ok answer carries no message |
| the consume read's parse | `:279` `const body=await r.json();` | no guard: a non-JSON answer throws into the silence line and the status is lost; a non-ok body without `error` yields an undefined message |
| the join read's shape | `:300` `j = await r.json();` | parse guarded, shape not: a `null` body throws on `j.exists`, an array body falls through the 404/429 branches; the parse failure keeps the silence line |
| `:257` in `mailAction` | - | already fixed by 1412; this card does not touch it |
| `:459` in `pull()` | `:458-:464` guard, `:465-:466` shape check | already correct: the parse is guarded, the body's `rev`/`state` are validated, and `pull()` answers `null` for every failure by design, so it has no status to publish. 1412's inventory listed it as unguarded; reading the site, it is not. This card leaves it alone. |

**The promise, which site it covers, and its one exception, in one sentence.** `consumeMailLink` and `join` publish the status the service sent - a 2xx included - and a defined message on every failure, including a body they cannot read and a non-ok body that carries no message of its own (there the message names the status); `authMode` publishes `unavailable`, the status and the service's own message on a non-ok answer, and refuses a body that is not a plain object; `join` carries all of that into its own answer instead of collapsing it; and the one exception is `join`'s two typed answers - the unknown code (404) and the rate limit (429) - which keep their existing status-less shape and are asserted by name below. At all three reads, only a `call` that never answered is silence, and silence carries `status:0` and the silence line.

**The two deliberate exceptions, named.** `join`'s 404 `{exists:false}` answer (`ok:false, unknown:true, error:'new code'`) and its 429 answer (`ok:false, error:'wait 10 min'`) keep their exact existing shape, which carries no status field. They are the page's own two typed answers, not failures of the kind this card is about, and the checks assert that shape, status-less, by name.

**1412's replay is separate evidence.** The `mailAction` card's own run (its candidate 10/10 and both arms 9/10) measured `:257`; it is quoted here as the reason `:257` is out of scope, and nothing in this card's counts includes it.

**The shapes each read can return, one by one.**

| site | shape | what the caller must get |
| --- | --- | --- |
| `authMode` | 502 + non-JSON body | `unavailable:true`, `status:502`, a message that names 502 |
| `authMode` | 400 + JSON `{error}` | `unavailable:true`, `status:400`, the service's own message |
| `authMode` | 200 + JSON `null` | `unavailable:true`, `status:200` |
| `authMode` | 200 + JSON array | `unavailable:true`, `status:200` |
| `authMode` | 200 + JSON object | the object itself |
| `authMode` | `call` throws | `unavailable:true`, `status:0`, no service message |
| `join` (through `authMode`) | config 400 + `{error}` | `ok:false`, `status:400`, the service's own message - and no `/join` request sent |
| `join` (through `authMode`) | config 200 + non-JSON body | `ok:false`, `status:200`, a body failure, not the silence line |
| `join` (through `authMode`) | config `call` throws | `ok:false`, `status:0`, the silence line |
| `consumeMailLink` | 502 + non-JSON body | `ok:false`, `status:502`, not the silence line |
| `consumeMailLink` | 200 + non-JSON body | `ok:false`, `status:200`, not the silence line |
| `consumeMailLink` | 200 + JSON `null` | `ok:false`, `status:200` |
| `consumeMailLink` | 200 + JSON array | `ok:false`, `status:200` |
| `consumeMailLink` | 400 + JSON `{error}` | `ok:false`, the service's own message, `status:400` |
| `consumeMailLink` | 400 + JSON `{}` | `ok:false`, a defined message that names 400, `status:400` |
| `consumeMailLink` | 200 + JSON object with a grant | `ok:true`, `grant:true` |
| `consumeMailLink` | `call` throws | `ok:false`, `status:0`, the silence line |
| `join` | 502 + non-JSON body | `ok:false`, `status:502`, not the silence line |
| `join` | 200 + JSON `null` | `ok:false`, `status:200`, not the silence line |
| `join` | 200 + JSON array | `ok:false`, `status:200`, not the silence line |
| `join` | 400 + JSON `{error}` | `ok:false`, the service's own message, `status:400` |
| `join` | 200 + JSON `{token,created}` | `ok:true`, `created:true`, `admin:false` |
| `join` | 404 + `{exists:false}` | `ok:false`, `unknown:true`, `error:'new code'`, no status - the exception above |
| `join` | 429 + `{retryInSeconds}` | `ok:false`, `error:'wait 10 min'`, no status - the exception above |
| `join` | `call` throws | `ok:false`, `status:0`, the silence line |

**The inventory this card leaves in the record.** Unguarded or shape-blind reads after this card: none in the mail family this card names. Guarded ones this card does not touch: `:266` `bindEmail`, `:355`, `:376`, `:392`, `:498`, and `pull()`'s own at `:458`. Silence lines this card does not touch: `:270`, `:285`, `:304`, `:319`, `:367`, `:380`, `:414`.

**Rule 173 and 174, stated plainly.** The fixture runs the real `authMode`, `consumeMailLink` and `join` with `call` standing in for the network and reads the object the page acts on - `ok`, `error`, `status`, `unavailable`, `unknown` - and `files/claim-fields.txt` lists exactly those. What the page renders from those objects belongs to `account.js` and is named outside this card.

## What the change must do

One behaviour at three reads, measured through the caller where the caller is the defect: the answer decides, every failure keeps its status and a defined message, only a plain object on an ok answer is a record, only a call that never answered is silence, and `join` carries a config refusal into its own answer instead of collapsing it. 30 checks measure the patched bytes (four read the source, twenty-six run the functions - one per shape, plus the caller's own answer and the call it does not make) and 6 the pinned baseline, where they must confirm the defect is there.

**The red arms, and what each is evidence of.** The fail sets are these numbers, and `files/arms.tsv` carries the same names: `run.sh` compares each arm's failing set with the set its row names.

| arm | kind | the checks it must fail | count |
| --- | --- | --- | --- |
| `config-trusts-any-shape` | payload | `the-config-read-checks-the-shape`, `a-null-config-is-unavailable`, `an-array-config-is-unavailable` | 3 of 30 |
| `consume-parse-is-unguarded` | payload | `the-consume-read-checks-the-shape`, `a-non-json-consume-keeps-its-status`, `a-200-non-json-consume-is-not-a-success`, `a-null-consume-body-is-not-a-success`, `an-array-consume-body-is-not-a-success`, `a-consume-error-keeps-its-service-message`, `a-consume-error-without-a-message-names-the-status` | 7 of 30 |
| `join-drops-the-status` | payload | `a-non-json-join-keeps-its-status-and-says-answered`, `a-null-join-body-keeps-its-status`, `an-array-join-body-keeps-its-status` | 3 of 30 |
| `join-collapses-the-config-refusal` | payload | `the-join-answer-carries-the-config-status`, `a-config-refusal-reaches-the-join-answer`, `a-broken-config-reaches-the-join-answer`, `a-join-whose-config-never-answered-is-silence` | 4 of 30 |

## What it must not break

`mailAction` (1412's fixed bytes are untouched), `bindEmail`, `join`'s 404 and 429 answers, a successful consume that carries a grant, a plain config object, a successful join, the fact that a refused config sends no `/join` request, and the silence lines this card does not touch.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-mail-family-guards-the-other-three-reads.patch`, applicable to the pinned `sync.js`, carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
