# W-gdb-004 row 52 uniform ABI fixtures
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-004

```packet-json
[product source removed 2026-12-25: 37 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
live parameters reach the renderer through a typed per-frame uniform block (195b-52 "validated uniform-consumer boundary"). the block's byte layout has no external golden fixtures: a layout drift (alignment, size, field order) silently corrupts every rendered frame.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav).
- real source: Sources/uniform-packing-tests/main.swift (sha256 11bbe1cc, 2415B) - the existing 37-check packing suite entry; the uniform block types it imports (GorAVMetalPresenter, same pin).
- real test command: swift run uniform-packing-tests (currently 37 PASS on Linux, Swift 6.1.2).

## expected behaviour
a fixture kit: byte-layout spec (alignment, endianness, size stability across versions), a generator emitting parameter-vector frames across the crop/color/transform classes, golden byte images, a decode checker asserting field offsets/values round-trip, and the version-bump case where the consumer rejects a mismatched layout version as a typed error, never silently reinterpreting.

## exact call site and interface
the uniform block type consumed by uniform-packing-tests; kit rides as fixtures + checker the suite adopts.

## pinned ABI decisions (integrator, 2026-11-15)
the uniform block is @frozen FrameUniforms (Sources/GorAVPlaybackCore/RenderGraph.swift, same pin): laneCount = 16, 16 lanes x 4 bytes = 64 bytes via packedBytes(); fixed lane order: frameWidth F32, frameHeight F32, fitModeID U32, reserved0 U32, cropX F32, cropY F32, cropW F32, cropH F32, panX F32, panY F32, log2Zoom F32, flags U32, toneCurveID U32, srcPeakNits F32 (default 100), dstPeakNits F32 (default 100), saturation F32 (default 1); little-endian; the MSL Uniforms struct in StagePassShader.source mirrors this lane for lane (asserted at the seam).
version-reject ABI (integrator decision - no version field exists at the pin): the kit defines layoutVersion = 1 bound to (laneCount 16, byteCount 64, the lane order above); the decode checker rejects any other (laneCount, byteCount, order) as typed LayoutVersionMismatch(expected: 1), never silently reinterpreting. a later product-side version lane bumps the constant.

## behaviour that must not change
the 37 existing checks stay green; the shader seam stays embedded-source (StagePassShader.source compiled once via makeLibrary(source:) at MetalStagePass.init - no .metal build step); this kit is offline bytes only, no GPU claim.

## acceptance test (from the product repo)
golden images reproduce byte-identically from the generator seed; flipping one golden byte fails the checker; swift run uniform-packing-tests with the kit integrated stays green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/uniform-packing-tests/main.swift (sha256 11bbe1cc, lines 1-50 of 50)
```swift id=source1
[product source removed 2026-12-25: 40 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVMetalPresenter/core/StagePass.swift (sha256 9d3a46b3, lines 1-60 of 143)
```swift id=source2
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"layoutVersion":1,"laneCount":16,"byteCount":64,"laneOrder":["frameWidth","frameHeight","fitModeID","reserved0","cropX","cropY","cropW","cropH","panX","panY","log2Zoom","flags","toneCurveID","srcPeakNits","dstPeakNits","saturation"],"vector":{"frameWidth":1920,"frameHeight":1080,"cropW":0.5,"cropH":0.5,"toneCurveID":2,"srcPeakNits":1000,"dstPeakNits":100,"saturation":1},"goldenLE64B":"<deliverable-generated hex>"}
```
