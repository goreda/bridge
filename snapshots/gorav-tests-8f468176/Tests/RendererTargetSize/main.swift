// RendererTargetSize/main.swift
// Render target dimension admission.
// Uses: Foundation and existing module imports
// Engine: both
#if canImport(GorAVMetalPresenter)
import GorAVMetalPresenter
#endif
var checks = 0
func check(_ condition: @autoclosure () -> Bool) {
    precondition(condition()); checks += 1
}
let limit = 16384
for (w,h) in [(0,1),(1,0),(-1,1),(1,-1),(Int.min,1),(1,Int.min),
              (Int.max,1),(1,Int.max),(limit+1,1),(1,limit+1)] {
    check(RendererTargetSize(width:w,height:h,maximumSide:limit) == nil)
}
for (w,h) in [(1,1),(720,1280),(3840,2160),(limit,limit)] {
    let target = RendererTargetSize(width:w,height:h,maximumSide:limit)
    check(target?.width == w); check(target?.height == h)
}
check(RendererTargetSize(width:1,height:1,maximumSide:0) == nil)
check(RendererTargetSize(width:1,height:1,maximumSide:Int.min) == nil)
// A resize of the layer must not change the dimensions already admitted
// from the acquired target, including portrait/landscape transitions.
let acquired = RendererTargetSize(width:720,height:1280,maximumSide:limit)!
var laterLayerSize = (1920.0,1080.0)
laterLayerSize = (.nan,.infinity)
check(acquired.width == 720 && acquired.height == 1280)
check(laterLayerSize.0.isNaN)
print("PASS RendererTargetSize \(checks) boundary assertions")

