# drop-discards-a-rejected-font

Project: middots. Kind: measure.

One claim: the drop handler throws away a rejected font silently. `app.js:1416-1419` wraps each `addFontFile` call in a `try`
whose `catch` is empty, so a font the add refuses leaves no note, no count and no entry; the drop hint was already cleared at
`:1409`, `setUploads([...UPLOADED])` at `:1421` shows the shelf without it, and the only survivor named is `last` at `:1422`.

| what | value |
| --- | --- |
| the loop | `:1415` `for (const f of files) {` |
| the add | `:1417` `last = await addFontFile(f, {...})` |
| the catch | `:1418` `} catch {` with `:1419` `}` empty |
| `showNote` calls inside the handler `:1407-1426` | 0 |
| a count of refused files | none |
| the hint cleared before the loop | `:1409` `hint(false)` |

The question: when a dropped font is refused, what does the reader see, given that the shelf redraws at `:1421` and the hint
is already gone at `:1409`?

## What this card does not say

It does not say `addFontFile` refuses anything in particular, and it does not ask for a new message. It does not touch the
picker path at `:1384-1388`, which lets its error propagate to its caller. It reports that the drop path has one empty catch
per file, no note in the handler, no count, and that the visible state is redrawn either way.

The scope is desk-read: this slice is `app.js` lines 1,404-1,426 of the 3,220-line file at `e64098d5`, shipped whole in the
range, with the file's own sha256 in `files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` notes the failure, `arm2`
drops the assignment that names the added face.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
