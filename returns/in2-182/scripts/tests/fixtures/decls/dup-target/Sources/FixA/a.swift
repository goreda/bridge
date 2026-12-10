import Foundation

public struct FixAlpha {
    public let v: Int
}

public enum FixChoice {
    case one
    case two(Int)
}

public func fixHelper(value: Int) -> Int {
    value + 1
}
