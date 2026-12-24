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

extension Plane.Junction: Equatable {
    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.line(let left), .line(let right)): left == right
        case (.parallel, .parallel), (.coinciding, .coinciding): true
        default: false
        }
    }
}

extension Plane.Junction: Hashable {
    @inlinable
    public func hash(into hasher: inout Hasher) {
        switch self {
        case .line(let line):
            hasher.combine(0 as UInt8)
            hasher.combine(line)

        case .parallel:
            hasher.combine(1 as UInt8)

        case .coinciding:
            hasher.combine(2 as UInt8)
        }
    }
}

extension Plane.Junction: Sendable where Scalar: Sendable {}
