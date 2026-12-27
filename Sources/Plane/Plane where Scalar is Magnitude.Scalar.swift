public import Bounding
public import Line
public import Magnitude
public import Point
public import Ray
public import Segment
public import Vector

extension Plane where Scalar: Magnitude.Scalar {
    @inlinable
    public func meeting(
        _ line: Line<Point<3, Scalar>, Vector<3, Scalar>>,
        within tolerance: Magnitude<Scalar>
    ) -> Meeting {
        guard let along = crossing(of: line.direction) else {
            return side(of: line.point, within: tolerance) == .on ? .contained : .parallel
        }
        let reach = -height(of: line.point) / along.slope
        return .point(Point(coordinates: line.point.coordinates + along.unit.scaled(by: reach)))
    }

    @inlinable
    public func meeting(
        _ ray: Ray<Point<3, Scalar>, Vector<3, Scalar>>,
        within tolerance: Magnitude<Scalar>
    ) -> Meeting {
        let starts = side(of: ray.origin, within: tolerance) == .on
        guard let along = crossing(of: ray.direction) else { return starts ? .contained : .parallel }
        if starts { return .point(ray.origin) }
        let reach = -height(of: ray.origin) / along.slope
        guard reach > .zero else { return .beyond }
        return .point(Point(coordinates: ray.origin.coordinates + along.unit.scaled(by: reach)))
    }

    @inlinable
    public func meeting(_ segment: Segment<Point<3, Scalar>>, within tolerance: Magnitude<Scalar>) -> Meeting {
        switch (side(of: segment.start, within: tolerance), side(of: segment.end, within: tolerance)) {
        case (.on, .on):
            return .contained

        case (.on, _):
            return .point(segment.start)

        case (_, .on):
            return .point(segment.end)

        case (.front, .behind), (.behind, .front):
            let (start, end) = (height(of: segment.start), height(of: segment.end))
            return .point(segment.start.interpolated(to: segment.end, at: start / (start - end)))

        case (.front, .front), (.behind, .behind):
            let climb = height(of: segment.end) - height(of: segment.start)
            return climb.magnitude > tolerance.value ? .beyond : .parallel
        }
    }

    @inlinable
    public func junction(with other: Self, within tolerance: Magnitude<Scalar>) -> Junction {
        let turn = normal.vector.cross(other.normal.vector)
        let cosine = normal.dot(other.normal)
        let square = turn.dot(turn)
        let apart = (offset - (cosine < .zero ? -other.offset : other.offset)).magnitude
        let parallel: Junction = apart > tolerance.value ? .parallel : .coinciding
        do throws(Line<Point<3, Scalar>, Vector<3, Scalar>>.Error) {
            guard !Size.isRounding(square.squareRoot()) else { throw .zeroDirection }
            let first = normal.vector.scaled(by: (offset - other.offset * cosine) / square)
            let second = other.normal.vector.scaled(by: (other.offset - offset * cosine) / square)
            return .line(try Line(point: Point(coordinates: first + second), direction: turn))
        } catch {
            return parallel
        }
    }

    @inlinable
    func crossing(of direction: Vector<3, Scalar>) -> (unit: Vector<3, Scalar>, slope: Scalar)? {
        var largest: Scalar = .zero
        for index in 0..<3 {
            largest = Swift.max(largest, direction.components[index].magnitude)
        }
        let reduced = direction.map { $0 / largest }
        let length = reduced.length
        let unit = reduced.map { $0 / length }
        let slope = normal.vector.dot(unit)
        guard !Size.isRounding(slope.magnitude) else { return nil }
        return (unit, slope)
    }
}

extension Plane where Scalar: Magnitude.Scalar & BinaryFloatingPoint & Sendable {
    @inlinable
    public func position(of box: Bounding.Box<Scalar>, within tolerance: Magnitude<Scalar>) -> Position {
        let height = normal.vector.dot(box.centre) - offset
        var reach: Scalar = .zero
        for index in 0..<3 {
            reach += normal.vector.components[index].magnitude * (box.upper.components[index] - box.lower.components[index]) / 2
        }
        let isAhead = height + reach > tolerance.value
        let isBehind = height - reach < -tolerance.value
        return isAhead ? (isBehind ? .across : .front) : (isBehind ? .behind : .on)
    }
}
