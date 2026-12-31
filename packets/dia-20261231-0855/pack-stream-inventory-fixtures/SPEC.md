# SPEC: pack-stream-inventory-fixtures

kind: pack
source tree: goreda/instinct
source path: archive/gor/Tests/gorTests/StreamInventoryFixtures/
payload root: files/StreamInventoryFixtures/
entries: 24, bytes: 716872, distinct blobs: 22
excluded, named and not re-encoded: att.mkv (embedded NotoSansTelugu-CondensedThin.ttf) and aac/att.mkv (embedded f.ttf)

The base is the bytes at refs/heads/lane/grain/mask-presented-frame, rev
f7204808507604f553415890c6eaa5a6d19b569f, in goreda/instinct. Every shipped file is that base blob byte for byte;
files/pins.tsv names each one with the base blob sha256 it was cut from, so a reader can check a shipped file
against the bytes it claims to be.
