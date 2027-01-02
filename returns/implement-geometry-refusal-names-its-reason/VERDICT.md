# implement-geometry-refusal-names-its-reason - the desk's verdict

**Label: (d) nobody owns it, and the change is not in the tree.** Written 2027-01-02, from a measurement the desk
made that day, because the card carried an acceptance with no document behind it.

**What the return claims.** Two edits in `MetalRenderer.swift`: `RendererCounters` gains `public var
geometryRefusals = 0`, and `encode`'s catch narrows to `} catch StagePassError.unsupportedParameters { countersAdd {
$0.geometryRefusals += 1 }; return false }` followed by a bare `} catch { return false }`. A frame refused because
its stage geometry is unsupported then counts as exactly that instead of as an anonymous refusal.

**What the desk measured.** In the gorav tree copy it holds, `MetalRenderer.swift` (sha256 `ba4503f9...`, 2818
lines) carries `public var presentErrors = 0` at `:189`, the bare `} catch { return false }` at `:2280`, and
`geometryRefusals` **zero times**. Nothing in the tree carries the counter the card asks for.

**Why (d).** The behaviour is not present, so this is not `already-present`; no landing is attached to a blocker, so
it is not `landing-hangs-on-something`; and no seat has taken it. It is unclaimed work with a measured answer behind
it.

**What is not claimed.** No product build and no runtime: Metal runs on macOS and this desk runs Linux. The card's own
text says the same and names its text arms as the witness the lab must supply.
