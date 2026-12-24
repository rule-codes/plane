public import Point

extension Plane {
    @frozen public enum Meeting {
        case point(Point<3, Scalar>)
        case contained
        case parallel
        case beyond
    }
}

extension Plane.Meeting: Equatable {
    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.point(let left), .point(let right)): left == right
        case (.contained, .contained), (.parallel, .parallel), (.beyond, .beyond): true
        default: false
        }
    }
}

extension Plane.Meeting: Hashable {
    @inlinable
    public func hash(into hasher: inout Hasher) {
        switch self {
        case .point(let point):
            hasher.combine(0 as UInt8)
            hasher.combine(point)

        case .contained:
            hasher.combine(1 as UInt8)

        case .parallel:
            hasher.combine(2 as UInt8)

        case .beyond:
            hasher.combine(3 as UInt8)
        }
    }
}

extension Plane.Meeting: Sendable where Scalar: Sendable {}
