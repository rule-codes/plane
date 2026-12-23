public import Point

extension Plane {
    @frozen public enum Meeting {
        case point(Point<3, Scalar>)
        case contained
        case parallel
        case beyond
    }
}

extension Plane.Meeting: Equatable {}
extension Plane.Meeting: Hashable {}
extension Plane.Meeting: Sendable where Scalar: Sendable {}
