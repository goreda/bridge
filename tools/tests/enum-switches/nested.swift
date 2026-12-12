// EXPECT: ENUM_SWITCH_OK enums=2 cases=4
enum Outer {
    case one, two
    var description: String { switch self { case .one: return "1"; case .two: return "2" } }
    enum Inner {
        case a, b
        var description: String { switch self { case .a: return "a"; case .b: return "b" } }
    }
}
