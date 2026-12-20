# keep-the-mail-status

Project: middots. Kind: change.

The ask, from the `mail-action-loses-the-server-answer` return (18:34): keep the answer the service gave. `sync.js:266` parses
the body unguarded, so a body this page cannot parse throws and `:268` answers "the sync service did not answer"; the status
is lost either way. The lab's own words: one path turns a parse failure into "no answer", the sibling keeps HTTP
success/failure, and neither keeps the numeric status.

| what | value |
| --- | --- |
| the call | `:265` `const r=await call(...)` |
| the unguarded parse | `:266` `const body=await r.json();` |
| the answer on failure | `:268` `{ok:false,error:'the sync service did not answer'}` |
| the numeric status in that answer | 0 |
| the guarded sibling | `:275` `await r.json().catch(()=>({}))`, `:276` checks `r.ok` |

## What the change must do

1. Both the transport answer and its numeric status reach the caller: an answer that arrived is reported as an answer, with
   its status, even when its body cannot be parsed.
2. "Did not answer" stays for the case where nothing came back at all - a thrown fetch - and is not used for a body this page
   could not read.
3. The guarded sibling at `:275-276` gets the same status field, so the two paths answer in one shape.

## What it must not break

The `{ok, error}` shape every caller already reads, the messages shown to the reader, and the grant handling in
`bindEmail` at `:272-278`.

The scope is desk-read: this slice is `sync.js` lines 258-282 of the 722-line file at `e64098d5`, shipped whole in the range,
with the file's whole-file sha256 in `files/pins.tsv`. The desk check proves the gap at the pin; the build and the page are the
lab's. Reverse arms in `files/arms.tsv`: `arm1` guards the parse, `arm2` carries the status.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
