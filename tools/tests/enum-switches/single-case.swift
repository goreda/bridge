// EXPECT: ENUM_SWITCH_OK enums=1 cases=1
enum Only {
    case one
    var description: String { switch self { case .one: return "1" } }
}
