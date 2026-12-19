# Bridge security model

The bridge is public. That is a property, not an accident: a lab with no account can read a packet at a named
commit. The price is that nothing private may travel through it. This file says what may, what may not, and what
stops a push.

## 1. The bridge carries text, not bytes

A packet carries card text, synthetic fixtures, digests and line tables. A digest is a fact about bytes, not the
bytes: a sha256 travels, the file it names does not.

## 2. Real bytes travel on the private channel

Product source, recorded logs, media records, and anything carrying a home path, a user name or a session id go as
an i2i attachment, or stay in a private repo. They do not appear in a packet, a card, an inbox line or a return
filed to the bridge.

## 3. Two gates run before a push

- `tools/check-card-privacy.py` over the packets being placed: one card at a time, `HOME_PATH`, `SESSION_ID`,
  `SESSION_FIELD`, `MEDIA_TAG`, `MEDIA_FILE`. A finding stops the cut.
- `tools/check-bridge-privacy.py` over the tree: the same classes plus `/home/<user>/`, at git speed, over the
  authored surface (`docs/`, `returns/`, packet `TASK.md` files, root markdown and the inbox/queue files).
  `--all` widens it to the imported trees, which are reported but are copies of what was already sent.

`FAIL` classes stop a push. `WARN` classes are printed and do not.

## 4. Masking happens at the source

A recorded line is tokenised before it leaves the private box: the path, the session id and the media name become
`<capture-path>`, `<session>` and `<output-path>` there, and the numbers that matter survive. A card that needs a
line carries the synthetic line with the product's field names and the recorded numbers as numbers.

## 5. What a card says about it

A card whose input is synthetic says so in its own text, and its return rule says the real line does not come back
over this bridge. A card that cannot say that does not go out.

## 6. History is not rewritten

Packets already on the bridge keep their text. Where a card carried real bytes, the card was withdrawn and the
withdrawal is recorded in `returns/`, with the reason and the lab's own measurements left in place.
