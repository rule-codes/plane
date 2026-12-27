public import Point
public import Polygon
public import Vector

extension Plane {
    @usableFromInline
    struct Cut {
        @usableFromInline var corners: [Corner] = []
        @usableFromInline var line: [Point<3, Scalar>] = []

        @inlinable
        init(_ places: [Point<3, Scalar>], sides: [Side], by plane: Plane) {
            corners.reserveCapacity(places.count + 2)
            for (place, side) in zip(places, sides) {
                let corner = Corner(place, on: side)
                if let last = corners.last { cross(from: last, to: corner, by: plane) }
                corners.append(corner)
            }
            if let first = corners.first, let last = corners.last {
                cross(from: last, to: first, by: plane)
                rank(from: first.place.coordinates, along: plane)
            }
        }
    }
}

extension Plane {
    @inlinable
    static func turn<Corner>(of corners: [Corner], from place: (Corner) -> Vector<3, Scalar>) -> Vector<3, Scalar> {
        var last = corners.last.map(place)
        var turn = Vector<3, Scalar>.zero
        for corner in corners {
            let next = place(corner)
            if let last { turn += last.cross(next) }
            last = next
        }
        return turn
    }
}

extension Plane.Cut {
    @inlinable
    mutating func cross(from last: Corner, to next: Corner, by plane: Plane) {
        switch (last.side, next.side) {
        case (.front, .behind): cross(from: last.place, to: next.place, by: plane)
        case (.behind, .front): cross(from: next.place, to: last.place, by: plane)
        default: break
        }
    }

    @inlinable
    mutating func cross(from front: Point<3, Scalar>, to behind: Point<3, Scalar>, by plane: Plane) {
        let (above, below) = (plane.height(of: front), plane.height(of: behind))
        corners.append(Corner(front.interpolated(to: behind, at: above / (above - below)), on: .on))
    }

    @inlinable
    mutating func rank(from origin: Vector<3, Scalar>, along plane: Plane) {
        let direction = plane.normal.vector.cross(Plane.turn(of: corners) { $0.place.coordinates - origin })
        var order: [(reach: Scalar, corner: Int)] = []
        for (index, corner) in corners.enumerated() where corner.side == .on {
            order.append(((corner.place.coordinates - origin).dot(direction), index))
        }
        order.sort { $0 < $1 }
        line.reserveCapacity(order.count)
        for (rank, entry) in order.enumerated() { line.append(corners[entry.corner].ranked(rank)) }
    }

    @inlinable
    func parts(_ side: Plane.Side) -> [Polygon<Point<3, Scalar>>] {
        var chains = chains(on: side)
        var ends = chains.enumerated().map { (rank: $1.end.rank, chain: $0) }
        var starts = chains.enumerated().map { (rank: $1.start.rank, chain: $0) }
        ends.sort { $0.rank < $1.rank }
        starts.sort { $0.rank < $1.rank }
        for (end, start) in zip(ends, starts) { chains[end.chain].next = start }
        var parts: [Polygon<Point<3, Scalar>>] = []
        for first in chains.indices {
            var points: [Point<3, Scalar>] = []
            var current = first
            while let (end, next) = chains[current].close(into: &points) {
                for place in between(end, next.rank) { Self.append(place, to: &points) }
                current = next.chain
            }
            if let part = Self.polygon(points) { parts.append(part) }
        }
        return parts
    }

    @inlinable
    func chains(on side: Plane.Side) -> [Chain] {
        var chains: [Chain] = []
        var middle: [Point<3, Scalar>] = []
        var opening: (corner: Corner, before: [Point<3, Scalar>])?
        var start: Corner?
        for corner in corners {
            guard corner.side != side else {
                middle.append(corner.place)
                continue
            }
            if let start, !middle.isEmpty { chains.append(Chain(start: start, middle: middle, end: corner)) }
            if opening == nil { opening = (corner, middle) }
            start = corner
            middle = []
        }
        if let start, let opening {
            middle += opening.before
            if !middle.isEmpty { chains.append(Chain(start: start, middle: middle, end: opening.corner)) }
        }
        return chains
    }

    @inlinable
    func between(_ end: Int, _ start: Int) -> [Point<3, Scalar>] {
        end < start ? Array(inside(end..<start)) : start < end ? inside(start..<end).reversed() : []
    }

    @inlinable
    func inside(_ ranks: Range<Int>) -> ArraySlice<Point<3, Scalar>> {
        line[ranks].dropFirst()
    }

    @inlinable
    static func append(_ place: Point<3, Scalar>, to points: inout [Point<3, Scalar>]) {
        if points.last != place { points.append(place) }
    }

    @inlinable
    static func polygon(_ corners: [Point<3, Scalar>]) -> Polygon<Point<3, Scalar>>? {
        var points = corners
        while points.count > 1, points.first == points.last { points.removeLast() }
        guard points.count > 2 else { return nil }
        return Polygon(points[0], points[1], points[2], remaining: Array(points[3...]))
    }
}
