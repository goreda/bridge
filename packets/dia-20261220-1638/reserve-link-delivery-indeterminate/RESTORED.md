# Manifest restored 2026-12-25, after the return

This packet's manifest was rewritten on 25 December 2026 by the four-state regeneration, and 3 row(s) that the
earlier rewrite had dropped are back:

- `files/fixture/arm1/magic-link-routes.mjs`
- `files/fixture/arm2/magic-link-routes.mjs`
- `files/slices/magic-link-routes.mjs`

Each restored row says what the tree and the history can say about it: a file the packet holds is `present`, one
history shows a deleting commit for is `removed`, and one where neither the tree nor the history can confirm
anything is `unclassified` - recorded bytes and a digest, no file, no deletion.

**A re-run of this packet can therefore disagree with the return that sits beside it, and the return is the older
record.** Nothing in the check was changed; only the record of what the packet carries was restored.
