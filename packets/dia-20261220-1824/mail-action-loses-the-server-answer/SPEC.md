# mail-action-loses-the-server-answer

Project: middots. Kind: measure.

One claim: one mail path cannot tell "the service answered badly" from "the service did not answer". `sync.js:266` parses the
response body without a guard (`const body=await r.json();`), so a non-JSON body - a proxy's 502 page, an empty 204 - throws
inside the `try`, and the `catch` at `:268` returns `{ok:false,error:'the sync service did not answer'}`. The status code the
service did send is dropped. In the same file, `bindEmail` guards the identical parse at `:275`
(`const body=await r.json().catch(()=>({}));`) and then reports `r.ok` and `body.error` at `:276`.

| what | value |
| --- | --- |
| the call | `:265` `const r=await call(...)` |
| the unguarded parse | `:266` `const body=await r.json();` |
| the catch | `:268` returns "the sync service did not answer" |
| the status in that answer | 0 (no `r.status` on `:268`) |
| the guarded sibling | `:275` `await r.json().catch(()=>({}))`, then `:276` checks `r.ok` |

The question: when the mail service answers with a body this page cannot parse, does the reader learn that the server
answered, or only that nothing came back?

## What this card does not say

It does not say a proxy or a non-JSON answer is common, and it does not ask for a new message string. It does not touch the
server side, and it does not claim the sibling path is complete - `bindEmail` still reports "did not answer" for a thrown
fetch at `:279`. It reports that one path guards the parse and the other does not, and that the unguarded one drops the
status.

The scope is desk-read: this slice is `sync.js` lines 258-282 of the 722-line file at `e64098d5`, shipped whole in the
range, with the file's whole-file sha256 in `files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` guards the parse,
`arm2` carries the status into the answer.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
