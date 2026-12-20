# mailing-default-switches-on-storage-failure

Project: middots. Kind: measure.

One claim: the chosen mailing document changes when storage fails, and nothing says so. `admin.js:516` initialises the
selection with `useState(() => { try { return sessionStorage.getItem('middots-admin-mailing-file') || 'preview'; } catch { return 'copy'; } })`:
the normal fallback is `'preview'`, and the failure fallback is `'copy'`, a different document, with no note and no way for
the page to tell which one it got.

| what | value |
| --- | --- |
| the initialiser | `:516` `const [chosenMailing, setChosenMailing] = reactExports.useState(() => {...})` |
| the normal fallback | `'preview'` |
| the failure fallback | `'copy'` |
| a note on the switch | 0 in `:510-520` |
| the selected value | the document the mailing page acts on (`chosenMailing`) |

The question: when the stored choice cannot be read, should the page fall back to the same default it uses when nothing was
stored, or to a different document without saying so?

## What this card does not say

It does not say `sessionStorage` throws in practice, and it does not ask for a new message. It does not touch `setChosenMailing`
or any send path, and it does not claim a mailing went out with the wrong document. It reports two different fallbacks in one
initialiser, no note, and that the value is the document the page then acts on.

The scope is desk-read: this slice is `admin.js` lines 510-520 of the 1,179-line file at `e64098d5`, shipped whole in the
range, with the file's whole-file sha256 in `files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` makes both fallbacks
the same, `arm2` notes the switch.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
