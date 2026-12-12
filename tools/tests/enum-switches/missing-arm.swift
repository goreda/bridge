// EXPECT: ENUM_SWITCH_FAIL Incomplete missing beta
enum Incomplete {
    case alpha, beta
    var description: String {
        switch self {
        case .alpha: return "a"
        }
    }
}
