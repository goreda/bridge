// core/RendererTargetSize.swift
// Render target dimension admission.
// Uses: Foundation and existing module imports
// Engine: both
public struct RendererTargetSize: Equatable, Sendable {
    public let width: Int
    public let height: Int

    /// Why a target was refused. The failable init below answers `nil` for five
    /// different causes and the one call site cannot tell them apart; this names
    /// the cause, so a refusal is reportable instead of looking like no drawable.
    public enum Refusal: Error, Equatable, Sendable, CustomStringConvertible {
        public enum Field: String, Equatable, Sendable { case width, height, maximumSide }
        case nonPositive(field: Field, value: Int)
        case exceedsMaximum(field: Field, value: Int, maximum: Int)
        public var description: String {
            switch self {
            case .nonPositive(let field, let value):
                return "nonPositive(\(field.rawValue): \(value))"
            case .exceedsMaximum(let field, let value, let maximum):
                return "exceedsMaximum(\(field.rawValue): \(value) > \(maximum))"
            }
        }
    }

    private init(width: Int, height: Int) { self.width = width; self.height = height }

    /// Admission with the cause named. The maximum side is checked first, then
    /// width, then height, so a target wrong on both axes answers the same way on
    /// every run instead of depending on the order of a compound guard.
    public static func admit(width: Int, height: Int,
                             maximumSide: Int) -> Result<RendererTargetSize, Refusal> {
        guard maximumSide > 0 else { return .failure(.nonPositive(field: .maximumSide, value: maximumSide)) }
        guard width > 0 else { return .failure(.nonPositive(field: .width, value: width)) }
        guard height > 0 else { return .failure(.nonPositive(field: .height, value: height)) }
        guard width <= maximumSide else {
            return .failure(.exceedsMaximum(field: .width, value: width, maximum: maximumSide))
        }
        guard height <= maximumSide else {
            return .failure(.exceedsMaximum(field: .height, value: height, maximum: maximumSide))
        }
        return .success(RendererTargetSize(width: width, height: height))
    }

    /// Signature and behaviour preserved: `nil` exactly when `admit` fails, and the
    /// same five inputs that were refused before are refused now.
    public init?(width: Int, height: Int, maximumSide: Int) {
        guard case .success(let admitted) = RendererTargetSize.admit(width: width, height: height,
                                                                    maximumSide: maximumSide) else { return nil }
        self = admitted
    }
}

// Integer dimensions of an already acquired render target. No AppKit/Metal
// dependency so the admission boundary can be exercised off the GPU.
