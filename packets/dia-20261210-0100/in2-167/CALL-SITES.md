# in2-167 call sites (gorav b2521a2, read 2026-12-10 11:47)

- `Sources/GorAVMetalPresenter/core/MetalPresenter.swift:513`: effectiveVideoRect(drawableW:drawableH:frameW:frameH:...) is called here for the on-screen rect; this consumer must keep agreeing with the quad it draws

Test target file for the new lines: `Sources/hosttransform-tests/main.swift`.

Every file in files/ is the whole file at gorav b2521a2, copied by the desk through the repository read; the lab installs nothing from an older snapshot.
