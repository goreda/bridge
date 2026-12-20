# Vendor-provision overlay: goreda/instinct at ec7aa855eaeb3ce2015419bc5f3f75d5d6712979

Overlay these files onto `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5` to obtain these three files at
`ec7aa855e`; every other file is unchanged. (The two earlier overlays - `d13661aba-imports` and
`d13661aba-imports-sources` - are independent of this one.)

Three files: `archive/gor/tools/vendor-provision.py` with the pack and verify-pack pair added (153 lines), and the
two record tables it moved, `architecture/manifest.tsv` and `architecture/delivery.tsv`. `build.sh` is not in this
landing: the module-cache flag it is expected to carry has not landed, so no second capture is needed for it yet.

`MANIFEST.json` carries path, sha256, bytes and mode for the three.
