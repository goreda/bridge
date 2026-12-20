# custody-read-fails-as-nothing-held

Project: middots. Kind: measure.

One claim: the custody read reports the same thing when it fails and when it finds nothing. `app.js:299-311` builds
`const c = { local: [], base: [] };`, parses each held slot inside a `try` whose `catch` at `:306` is empty, wraps the whole
scan in a second `try` whose `catch` at `:308` is empty too, and returns `c` at `:310`. A corrupt entry, a storage that
refuses to enumerate, and an empty store all come back as the same empty pair, and nothing counts what was dropped. The
sibling that writes held values does count: `flushAdminCustody` at `:324-326` keeps a `left` list and returns whether
anything is left.

| what | value |
| --- | --- |
| the empty result | `:300` `const c = { local: [], base: [] };`, returned at `:310` |
| the per-entry catch | `:306` `catch { }` |
| the whole-scan catch | `:308` `} catch { }` |
| a count of dropped entries | 0 in `:302-308` |
| the counting sibling | `:324` `if (!ok) left.push(p);`, `:327` returns `left.length === 0` |

The question: when a held entry cannot be read or the store cannot be listed, does anything downstream learn that custody
was incomplete, or does it see "nothing held" and proceed?

## What this card does not say

It does not say the entries are lost: `:306` only skips a value it could not parse, and the raw storage item stays where it
is. It does not touch `writeHeld` (`:313-321`), which fails closed on its own. It reports that both catches are empty, that
the result cannot express a failure, and that the write path beside it does count.

The scope is desk-read: this slice is `app.js` lines 296-335 of the 3,220-line file at `e64098d5`, shipped whole in the
range, with the file's whole-file sha256 in `files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` makes the outer catch
return a different value, `arm2` counts the entries it drops.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
