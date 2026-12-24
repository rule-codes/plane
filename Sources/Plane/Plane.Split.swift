public import Magnitude
public import Point
public import Polygon

extension Plane {
    public struct Split {
        public let front: [Polygon<Point<3, Scalar>>]
        public let behind: [Polygon<Point<3, Scalar>>]
        public let on: [Polygon<Point<3, Scalar>>]

        @inlinable
        init(front: [Polygon<Point<3, Scalar>>], behind: [Polygon<Point<3, Scalar>>], on: [Polygon<Point<3, Scalar>>]) {
            self.front = front
            self.behind = behind
            self.on = on
        }
    }
}

extension Plane.Split: Equatable {
    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.front == rhs.front && lhs.behind == rhs.behind && lhs.on == rhs.on
    }
}

extension Plane.Split: Hashable {
    @inlinable
    public func hash(into hasher: inout Hasher) {
        hasher.combine(front)
        hasher.combine(behind)
        hasher.combine(on)
    }
}

extension Plane.Split: Sendable where Scalar: Sendable {}

extension Plane where Scalar: Magnitude.Scalar {
    @inlinable
    public func side(of point: Point<3, Scalar>, within tolerance: Magnitude<Scalar>) -> Side {
        let height = height(of: point)
        return height > tolerance.value ? .front : height < -tolerance.value ? .behind : .on
    }

    @inlinable
    public func split(_ polygon: Polygon<Point<3, Scalar>>, within tolerance: Magnitude<Scalar>) -> Split {
        let sides = polygon.vertices.map { side(of: $0, within: tolerance) }
        guard sides.contains(.front) else {
            return sides.contains(.behind)
                ? Split(front: [], behind: [polygon], on: []) : Split(front: [], behind: [], on: [polygon])
        }
        guard sides.contains(.behind) else { return Split(front: [polygon], behind: [], on: []) }
        let cut = Cut(polygon.vertices, sides: sides, by: self)
        return Split(front: cut.parts(.front), behind: cut.parts(.behind), on: [])
    }
}
