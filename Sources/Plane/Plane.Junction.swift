public import Line
public import Point
public import Vector

extension Plane {
    @frozen public enum Junction {
        case line(Line<Point<3, Scalar>, Vector<3, Scalar>>)
        case parallel
        case coinciding
    }
}

extension Plane.Junction: Equatable {}
extension Plane.Junction: Hashable {}
extension Plane.Junction: Sendable where Scalar: Sendable {}
