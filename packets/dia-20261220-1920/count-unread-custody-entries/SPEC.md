# count-unread-custody-entries

Project: middots. Kind: change.

The ask, from the `custody-read-fails-as-nothing-held` return (18:34): let the custody read report what it could not read.
`app.js:299-311` builds `const c = { local: [], base: [] };`, parses each held slot inside a `try` whose `catch` at `:306` is
empty, wraps the scan in a second `try` whose `catch` at `:308` is empty, and returns `c` at `:310`. The lab's narrowing: a
read error can return the same empty result as a successful empty read or partial data, and the counter beside it counts a
separate write's remainder, not read errors.

| what | value |
| --- | --- |
| the empty result | `:300`, returned at `:310` |
| the per-entry catch | `:306` `catch { }` |
| the whole-scan catch | `:308` `} catch { }` |
| read errors counted today | 0 |
| the sibling that counts | `:324` `left.push(p)`, `:327` returns `left.length === 0` |

## What the change must do

1. The result carries a count of entries it could not read, and whether the store could be listed at all - so a caller can
   tell "nothing held" from "held but unreadable".
2. Both catches feed that count instead of being empty, and the outer one also marks the listing failure.
3. `writeHeld` at `:313-321` and `flushAdminCustody` at `:322-328` keep their behaviour exactly: this change adds a report to
   the read, it does not change what a write does.

## What it must not break

The `{local, base}` shape every caller reads (`:331` indexes `[slot]`), the deduplication at `:301`, and the raw storage items:
an entry that cannot be parsed stays where it is.

The scope is desk-read: this slice is `app.js` lines 296-335 of the 3,220-line file at `e64098d5`, shipped whole in the range,
with the file's whole-file sha256 in `files/pins.tsv`. The desk check proves the gap at the pin; the build and the page are the
lab's. Reverse arms in `files/arms.tsv`: `arm1` counts a dropped entry, `arm2` makes the outer catch return a different value.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
