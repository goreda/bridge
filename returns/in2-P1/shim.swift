// LINUX TEST SHIM - NOT part of the return. Stands in for the CoreGraphics
// geometry types (Darwin-only) so the pure logic + checks execute on Linux.
// CGFloat itself comes from Foundation on both platforms.
import Foundation
struct CGPoint { var x: CGFloat; var y: CGFloat }
struct CGSize { var width: CGFloat; var height: CGFloat }
struct CGRect: Equatable {
    var x: CGFloat; var y: CGFloat; var width: CGFloat; var height: CGFloat
    var minX: CGFloat { x }; var minY: CGFloat { y }
    var maxX: CGFloat { x + width }; var maxY: CGFloat { y + height }
    var midX: CGFloat { x + width / 2 }; var midY: CGFloat { y + height / 2 }
}
