# implement-push-refusal-names-why-it-did-not-land

Project: middots. Kind: change.
Base: middots 6db9794

The files this card reads are `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, 639 lines, and `account.js`, sha256 `2520f684382cec290598e6489bd668150b4cb6a83458bc4eae1d1073b2814850`, 723 lines, both cut on the lane snapshot `6db9794`; the patch must apply to exactly those bytes.

**Recut 4, from the reviewer's finding.** Recut 3 read the status and called it an ACK: the landed sentence was chosen by `push.status === 200 && unsent`, and the real push answers `status:200, unsent:true` in three cases that are not ACKs at all - a 200 carrying HTML, a 200 whose rev is not an integer, and a save whose local confirm path throws after the response arrived. In all three the button said the save landed. In the other direction, a valid 201 ACK with a newer change pending fell through to "refused", because the branch named 200. Status is not an ACK. The fix is an explicit signal: `pushNow` publishes `ack:true` only when the response is a valid ACK **and** the local confirm path completed, kept separate from settlement (`ok`), and the button chooses the landed sentence only for `ack && unsent`. The leave guard stays strict in both directions: `ack && !unsent && !stillUnsent` is the one case that leaves.

**The census, stated before anyone asks (rule 179).** Of the 37 checks, **4 read source text and 33 run code** - 19 run the real `pushNow`, 12 run the real button body (`onClick: async () =>`), and 2 run `leaveStep` alone. The baseline arm answers 3 checks against the pinned bytes.

**Who calls this today (rule 172), and what each caller does with the answer.**

| caller | what it does | what happens to it here |
| --- | --- | --- |
| `account.js:483` (the leave button's click) | awaits `pushFlushed()` and decides whether to show a sentence or leave | reads the answer, through `leaveButton`; this is the one consumer that changes |
| `sync.js:635` (`pushFlushed`) | `return pushNow();` | passes the answer on unchanged - it uses it by returning it |
| `sync.js:398` (`changeCode`) | `await pushNow();` | does not use the result; it awaits the push and moves on, so an object changes nothing there |
| `sync.js:539` (the push timer) | `void pushNow()` | does not use the result; `void` discards it explicitly |
| `app.js:2338` | `await pushNow();` | discards the result, and `app.js` is not in this packet |
| `app.js:2414` | `void pushNow(true);` | discards the result, and `app.js` is not in this packet |

No third consumer was found in the files in this packet.

**The ask, from the desk's read of the lane snapshot.**

| what | where |
| --- | --- |
| the unguarded parse | `sync.js:575` `const j = await r.json();` |
| the swallow | `sync.js:586` `catch { ... return false; }` - a 500, a broken body, a merge and a dead network are one answer |
| the boolean | `sync.js:562`, `:577-585` - no status crosses to the page |
| the page's sentence | `account.js:484` - "try again once online" for a user whose connection is fine |

**The promise, in one sentence.** An answer from the service keeps the status it came with, `ack` is set only by a valid ACK whose local confirm path completed, settlement (`ok`) is carried apart from it, and a call that never answered carries `status:0` with `silence:true`; the exception is a push that was never attempted, which carries `status:0` with a `local` word and no `silence`. A body counts as a record only when it is a plain object with an integer `rev`.

**The shapes the push can return, one by one.**

| shape | what pushNow publishes |
| --- | --- |
| 200 or 201 + `{rev}` integer, nothing pending behind it | `ok:true`, `ack:true`, `status` as sent, `unsent:false` |
| 200 or 201 + `{rev}` integer, a newer change made during the call | `ok:false`, `ack:true`, `status` as sent, `unsent:true` |
| 200 + `rev` not an integer | `ok:false`, `status:200`, an `error`, no `ack` |
| 200 + non-JSON body | `ok:false`, `status:200`, an `error`, no `ack` |
| 500 + non-JSON body | `ok:false`, `status:500`, an `error` naming 500 |
| 500 + `{error}` | `ok:false`, `status:500`, the service's own message |
| 409 + `{rev,state}` where state is an object | `ok:false`, `status:409`, `merged:true`, merge callback once with that rev and state |
| 409 + `state:null` | `ok:false`, `status:409`, an `error`, no `merged`, no callback |
| 409 + `state` not an object | `ok:false`, `status:409`, an `error`, no `merged`, no callback |
| 409 + non-JSON body | `ok:false`, `status:409`, an `error`, no `merged` |
| `call` throws | `ok:false`, `status:0`, `silence:true` |
| 200, then recording it throws | `ok:false`, `status:200`, an `error`, no `ack` |
| sync not ready, profile joined | `ok:false`, `status:0`, `local:'not-ready'` |
| sync not ready, profile signed out | `ok:false`, `status:0`, `local:'signed-out'` |

**What the button does, counted - and each class driven through it.** The button's body is run with the real `pushNow` result and its five dependencies stubbed. A settled ACK leaves exactly once and runs each post-leave callback exactly once (200 and 201 both). An ACK with a newer change pending says the save landed and does not leave, and that case is produced inside the stubbed call, so the answer the button sees is the real one. A 200 carrying HTML, a 200 whose rev is not an integer, and a save that could not be recorded after the response each drive the real button to a sentence that does not say landed, with zero leaves. A refusal shows one sentence and does not leave. A merge says another device had newer changes. A push skipped for a signed-out profile says to sign in, a push skipped because sync is not ready says so, a push that reported nothing back says so, and "try again once online" is said only when the call never answered, except that a refusal names its own status instead.

**Rule 173 and 174, stated plainly.** The fixture runs the real `pushNow`, the real `leaveStep` and the real button body (`leaveButton` and the `onClick` that awaits it), with `call`, `pushFlushed`, `hasUnsent`, `setNote`, `leave`, `clearPrivate`, `onLeft` and the profile-change event stubbed, and counts what the button did. What the component renders with the sentence belongs to the component and is named outside this card.

## What the change must do

One behaviour at the leaf and the button a person touches: the answer keeps the status, `ack` is set only by a valid ACK whose local confirm path completed, settlement is carried apart from `ack`, a body is a record only as a plain object with an integer `rev`, the 409 answer merges once with exactly the payload the service sent, a response that arrived is never silence, a push that was not attempted says why, and the button leaves once - except that an ACK with a newer change pending keeps the page and says the save landed.

**The red arms, and what each is evidence of.** The fail sets are these numbers, and `files/arms.tsv` carries the same names.

| arm | kind | the checks it must fail | count |
| --- | --- | --- | --- |
| `parse-is-unguarded` | payload | `the-push-parse-is-guarded`, `a-500-with-a-broken-body-keeps-its-status` | 2 of 37 |
| `refusal-drops-the-status` | payload | `the-push-answer-carries-a-status`, `a-500-with-a-broken-body-keeps-its-status`, `a-service-refusal-keeps-its-own-message`, `a-409-with-a-null-state-is-a-refusal`, `a-409-with-a-state-that-is-not-a-record-is-a-refusal`, `a-409-with-a-broken-body-is-a-refusal` | 6 of 37 |
| `button-leaves-twice` | payload | `the-button-does-not-call-leave-itself`, `a-settled-push-leaves-once`, `a-settled-201-leaves-once` | 3 of 37 |
| `note-ignores-the-status` | payload | `a-500-refusal-names-its-status-and-does-not-leave`, `a-merge-shows-another-device`, `a-200-with-a-broken-body-does-not-say-landed`, `a-200-whose-rev-is-not-an-integer-does-not-say-landed`, `an-error-after-the-response-does-not-say-landed`, `a-201-ack-with-a-newer-change-says-landed` | 6 of 37 |
| `silence-on-a-response` | payload | `a-response-that-arrived-is-not-silence`, `an-error-after-the-response-is-not-an-ack` | 2 of 37 |
| `landed-named-as-refused` | payload | `a-save-that-landed-with-a-newer-change-says-so`, `a-201-ack-with-a-newer-change-says-landed`, `a-settled-push-with-a-later-change-does-not-leave` | 3 of 37 |
| `not-ready-named-as-sign-in` | payload | `a-not-ready-push-says-not-ready` | 1 of 37 |
| `lands-and-leaves-anyway` | payload | `a-save-that-landed-with-a-newer-change-says-so`, `a-201-ack-with-a-newer-change-says-landed`, `a-settled-push-with-a-later-change-does-not-leave` | 3 of 37 |
| `status-read-as-ack` | payload | `a-200-with-a-broken-body-does-not-say-landed`, `a-200-whose-rev-is-not-an-integer-does-not-say-landed`, `an-error-after-the-response-does-not-say-landed`, `a-201-ack-with-a-newer-change-says-landed`, `a-settled-201-leaves-once` | 5 of 37 |

`status-read-as-ack` is recut 3's defect, restored as an arm: it chooses the landed sentence by the status instead of by `ack`, and it is caught by the three non-ACK classes and by the 201 case at once.

## What it must not break

The 409 merge path itself (`onRemote(remoteRead(...))` runs once, with the service's own `rev` and `state`), the pending copy that survives a refusal, `hasUnsent`, `pushFlushed`'s capture step, the `changeCode` and timer call sites that do not use the answer, and the settled save that still leaves the page.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-push-refusal-names-why-it-did-not-land.patch`, applicable to the pinned `sync.js` and `account.js`, carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744` and `2520f684382cec290598e6489bd668150b4cb6a83458bc4eae1d1073b2814850`, the acceptance tests named above, and one LEDGER row.
