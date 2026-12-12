// EXPECT: ENUM_SWITCH_OK enums=1 cases=2
enum Fault {
    case origin(x: Int, y: Int), size(w: Int)
    var description: String {
        switch self {
        case .origin(let x, let y): return "\(x),\(y)"
        case .size(let w): return "\(w)"
        }
    }
}
