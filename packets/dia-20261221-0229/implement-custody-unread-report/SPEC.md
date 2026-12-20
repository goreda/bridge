# implement-custody-unread-report

Project: middots. Kind: change.

The ask, from the `count-unread-custody-entries` return (21:53): ship the report the card asked for. `app.js:299-311` builds
`const c = { local: [], base: [] };`, parses each held slot in a `try` whose `catch` at `:306` is empty, wraps the scan in a
second `try` whose `catch` at `:308` is empty, and returns `c` at `:310`. The lab's words: the read can return empty or partial
without reporting an error, the write-side remainder count is not a count of unread records, and changed source is needed to
verify that unread records and a listing failure are separated while write behaviour and raw records stay unchanged.

| what | value |
| --- | --- |
| the empty pair | `:300`, returned at `:310` |
| the per-entry catch | `:306` `catch { }` |
| the whole-scan catch | `:308` `} catch { }` |
| unread records counted | 0 |
| the sibling counter | `:324` `left.push(p)`, `:327` `left.length === 0` |
| the one caller that indexes the pair | `:331` `loadAdminCustody(scope)[slot]` |

The scan scope, named: one caller indexes the result (`:331` in this slice); the desk read this range and the file's 3,220
lines at `e64098d5`, and nothing outside that file was searched.

## What the change must do

1. The result carries how many entries could not be read and whether the store could be listed at all, so "nothing held" and
   "held but unreadable" are different answers.
2. Both catches feed those fields instead of being empty.
3. `writeHeld` (`:313-321`) and `flushAdminCustody` (`:322-328`) keep their behaviour exactly; raw storage items stay where
   they are.

## What it must not break

The `{local, base}` shape the caller indexes at `:331`, the deduplication at `:301`, and the fail-closed write at `:318`.

Acceptance is measurable in three parts: a corrupt held entry makes the unread count one and leaves the raw item in place; a
storage that refuses enumeration sets the listing flag; and `flushAdminCustody` returns exactly what it returns today for the
same pending list.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
