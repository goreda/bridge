# implement-mail-status-answer

Project: middots. Kind: change.

The ask, from the `keep-the-mail-status` return (21:53): ship the shared answer shape the card proposed. `sync.js:263-269`
answers `{ok:true,...body}` on success and `{ok:false,error:'the sync service did not answer'}` from its catch, so a body this
page cannot parse is reported as no answer; `bindEmail` at `:271-280` guards the same parse and checks `r.ok` but keeps no
status either. The lab recorded both facts and said the shared shape is a proposal without changed code.

| what | value |
| --- | --- |
| the call | `:265` `const r=await call(...)` |
| the unguarded parse | `:266` `const body=await r.json();` |
| the failure answer | `:268` no status, "did not answer" |
| the sibling | `:275` guarded parse, `:276` checks `r.ok`, no status |
| numeric statuses kept by either path | 0 |

## What the change must do

1. One answer shape carries `ok`, `error`, and the numeric `status` whenever the service answered at all; both paths return it.
2. A body that cannot be parsed is reported as an answer with its status, not as "did not answer"; "did not answer" stays for a
   thrown fetch, which is the only case with no status.
3. Callers keep reading `ok` and `error` exactly as today, so no call site changes for the shape to be correct.

## What it must not break

The grant handling in `bindEmail` at `:272-278`, the messages a reader sees, and the `attempts` bookkeeping around the call.

The scope is desk-read: this slice is `sync.js` lines 258-282 of the 723-line file at `e64098d5`, shipped whole in the range,
with the file's whole-file sha256 in `files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` guards the parse, `arm2` adds
the status to the catch answer.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
