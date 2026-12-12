// EXPECT: ENUM_SWITCH_OK enums=1 cases=3
enum Refusal: Equatable {
    case nonFinite(Double), negative(Double), other
    var kind: String {
        switch self {
        case .nonFinite, .negative: return "value"
        case .other: return "other"
        }
    }
}
