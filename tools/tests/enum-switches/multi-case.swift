// EXPECT: ENUM_SWITCH_OK enums=1 cases=5
enum Colour: String {
    case red, green, blue, alpha, beta
    var description: String {
        switch self {
        case .red: return "r"
        case .green: return "g"
        case .blue: return "b"
        case .alpha: return "a"
        case .beta: return "be"
        }
    }
}
