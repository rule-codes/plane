extension Plane {
    @frozen public enum Error: Swift::Error, Hashable, Sendable {
        case collinear
        case nonfinite
        case zeroNormal
    }
}
