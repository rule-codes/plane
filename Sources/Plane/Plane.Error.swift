extension Plane {
    @frozen public enum Error: Swift::Error, Hashable {
        case collinear
        case nonfinite
        case zeroNormal
    }
}
