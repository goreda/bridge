// EXPECT: ENUM_SWITCH_OK enums=1 cases=2
enum Payload {
    case kind(String, String)
    case bare
    var description: String {
        switch self {
        case .kind(let a, let b): return a + b
        case .bare: return "bare"
        }
    }
}
