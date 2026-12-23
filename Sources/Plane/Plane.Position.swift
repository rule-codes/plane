extension Plane {
    @frozen public enum Position: Hashable, Sendable {
        case front
        case behind
        case on
        case across
    }
}
