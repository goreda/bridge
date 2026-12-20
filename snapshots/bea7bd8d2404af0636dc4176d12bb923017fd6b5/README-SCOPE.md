# Delivery capture: goreda/instinct at bea7bd8d2404af0636dc4176d12bb923017fd6b5

Ref: `refs/heads/mac-source-sync-20261103` (the delivery line). Captured 2026-12-20 06:56 +03 by the desk.

Why it exists: four things on the delivery line could not be carded here because the bridge had no capture of
that tree - the import gate, the provider recipe, the build.sh whisper pin and the installed-version recorder.
`snapshots/LATEST` stops at 2026-11-07 and says so; the earlier captures carry other refs.

What is in it (product source only): `archive/gor/build.sh`, `archive/gor/INSTALLED-VERSION.tsv`,
`archive/gor/Sources/gor`, `archive/gor/Packages/gorav/Sources` with its `source-lock.json` and `Package.swift`,
`archive/gor/Tests/Structure`, `archive/gor/architecture`, `archive/gor/docs/receipts`,
`archive/gor/docs/MAC-SESSION.md`, and `archive/gor/tools/*.py|*.sh` at the top level.

What is not: `Packages/gorav-provider` tarballs, `tools/depth_analysis`, `tools/mac_frame_spike`,
`__pycache__`, `.build`, `node_modules`, `install-receipts`, and everything else outside that list.

Identity: none. `MANIFEST.json` carries the secret scan result: no private-key blocks, no `ghp_`/`sk-`/`AKIA`
tokens; the only addresses are `git@github.com` and placeholders; the `/Users/` hits are `/Users/Shared/gor-artifacts`, a
regex literal and a test fixture. Paths are repository-relative, so a card can name a file exactly as the
repository does.

`MANIFEST.txt` lists every file as `sha256  path`; `MANIFEST.json` carries path, sha256, bytes and mode for the
same set, 815 files, 23,472,446 bytes.
