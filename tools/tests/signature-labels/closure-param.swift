// Fixture: a declaration whose parameter list carries a closure type with an arrow and a default.
// The arrow's '>' must not close the generic depth, or the parameter after it is never split off.
func commitLike(_ ticket: Int, framePTS: Double, frameDigest: String,
                permit: (() -> Bool)? = nil, assign: () -> Void) -> Bool { true }
