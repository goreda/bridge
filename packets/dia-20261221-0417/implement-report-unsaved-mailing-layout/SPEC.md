# implement-report-unsaved-mailing-layout

Project: middots. Kind: change.
Base: middots 53bb8f1d

The ask, from the desk's own read of middots main `53bb8f1d` (04:17 +0300), in the read/safety family: the admin mailing panel
writes its whole layout to `middots-admin-mailing` on every change, and the write's failure is swallowed at `:107` - a full or
blocked storage leaves the admin looking at a layout the browser did not save, with nothing said. The panel already carries a
`problem` state (`:86`) and already shows it with `role: 'status'` (`:154`); the save path never touches it. The read at `:27`
answers `{}` for the same reason, so a stored layout that cannot be parsed comes back as the defaults.

| what | value |
| --- | --- |
| the layout key | `:22` `middots-admin-mailing` |
| the read | `:27` `JSON.parse(localStorage.getItem(KEY) \|\| '{}')` with `catch { return {}; }` |
| the problem state | `:86` `const [problem, setProblem] = reactExports.useState('');` |
| the swallowed save | `:107` the effect writes the whole layout and ends `} catch { }` |
| where problem is shown | `:154` `role: 'status'` |

The scan scope, named: this one file, `admin-mailing.js`, 164 lines at `53bb8f1d`. The desk searched it for writes of the layout
key (1: `:107`), reads of it (1: `:27`) and places the problem state is shown (1: `:154`). Nothing outside this file was searched;
the components that mount this panel are NOT_RUN on this side.

## What the change must do

1. A save that fails is reported: the panel's `problem` state carries the reason, in the status line it already renders, and a
   later successful save clears it. One reason never hides another: when a layout reason and a download reason exist in the same
   session, the status line carries both, the layout reason first. Combining the two with `||` is the shape that fails here - a
   layout warning that survives the session would swallow every download error that follows it, and the user would retry the
   wrong thing.
2. Nothing else is written on the failure path: no second key, no partial layout, no retry that overwrites the stored value.
3. A read that cannot parse the stored layout is reported the same way, instead of silently answering the defaults - and it
   writes nothing: the effect at `:107` runs on mount as well as on every change, so reporting the failure is not enough on its
   own. For an unreadable stored record there are zero writes on mount and zero on every later automatic save, the raw stored
   bytes stay exactly as they were, and the warning stays until the record is readable again.

## What it must not break

The key `middots-admin-mailing` (`:22`) and the exact JSON shape the effect writes today (the same ten fields); a working storage
still saves on the same dependency list (`:107`); the preview, the copy, the download and the `admin-mailing-file` session key are
untouched; the `problem` line keeps its `role: 'status'`; and the panel still renders when storage is unavailable.

Acceptance is measurable in five parts: with a storage whose `setItem` throws, a change leaves the panel's status line carrying
the failure reason and the stored value untouched; with a working storage the same key holds the same JSON as today and the status
line stays empty; an unparsable stored record sets the status and - on mount and on every later automatic save - writes nothing,
leaving the raw bytes byte-identical and the warning in place; an empty or readable store keeps today's save behaviour unchanged; and when an
unreadable stored layout and a failed download occur in the same session, both reasons appear in the status line, layout first,
and neither is lost.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `53bb8f1d`, the acceptance tests named above, and one LEDGER row.
