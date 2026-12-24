public import Point
public import Polygon
public import Vector

extension Plane {
    @usableFromInline
    struct Cut {
        @usableFromInline var vertices: [Point<3, Scalar>] = []
        @usableFromInline var sides: [Side] = []
        @usableFromInline var line: [Int] = []
        @usableFromInline var ranks: [Int] = []

        @inlinable
        init(_ corners: [Point<3, Scalar>], sides cornerSides: [Side], by plane: Plane) {
            for (index, corner) in corners.enumerated() {
                let next = (index + 1) % corners.count
                vertices.append(corner)
                sides.append(cornerSides[index])
                switch (cornerSides[index], cornerSides[next]) {
                case (.front, .behind): cross(from: corner, to: corners[next], by: plane)
                case (.behind, .front): cross(from: corners[next], to: corner, by: plane)
                default: continue
                }
            }
            let origin = vertices[0].coordinates
            let turn = Plane.turn(of: vertices) { $0.coordinates - origin }
            let direction = plane.normal.vector.cross(turn)
            let places = vertices.map { ($0.coordinates - origin).dot(direction) }
            line = vertices.indices.filter { sides[$0] == .on }.sorted { (places[$0], $0) < (places[$1], $1) }
            ranks = Array(repeating: 0, count: vertices.count)
            for (rank, vertex) in line.enumerated() { ranks[vertex] = rank }
        }
    }
}

extension Plane {
    @inlinable
    static func turn(
        of corners: [Point<3, Scalar>],
        from place: (Point<3, Scalar>) -> Vector<3, Scalar>
    ) -> Vector<3, Scalar> {
        guard var last = corners.last.map(place) else { return .zero }
        var turn = Vector<3, Scalar>.zero
        for corner in corners {
            let next = place(corner)
            turn += last.cross(next)
            last = next
        }
        return turn
    }
}

extension Plane.Cut {
    @inlinable
    mutating func cross(from front: Point<3, Scalar>, to behind: Point<3, Scalar>, by plane: Plane) {
        let (above, below) = (plane.height(of: front), plane.height(of: behind))
        vertices.append(front.interpolated(to: behind, at: above / (above - below)))
        sides.append(.on)
    }

    @inlinable
    func parts(_ side: Plane.Side) -> [Polygon<Point<3, Scalar>>] {
        let chains = chains(on: side)
        let isForward = side == .front
        let ahead: (Int, Int) -> Bool = { isForward ? ranks[$0] < ranks[$1] : ranks[$0] > ranks[$1] }
        let ends = chains.indices.sorted { ahead(chains[$0].end, chains[$1].end) }
        let starts = chains.indices.sorted { ahead(chains[$0].start, chains[$1].start) }
        var following = Array(chains.indices)
        for (end, start) in zip(ends, starts) { following[end] = start }
        var isUsed = Array(repeating: false, count: chains.count)
        var parts: [Polygon<Point<3, Scalar>>] = []
        for first in chains.indices where !isUsed[first] {
            var corners: [Int] = []
            var current = first
            while !isUsed[current] {
                isUsed[current] = true
                corners += [chains[current].start] + chains[current].middle + [chains[current].end]
                corners += between(chains[current].end, chains[following[current]].start)
                current = following[current]
            }
            if let part = polygon(corners) { parts.append(part) }
        }
        return parts
    }

    @inlinable
    func chains(on side: Plane.Side) -> [Chain] {
        vertices.indices.compactMap { start in
            var vertex = (start + 1) % vertices.count
            guard sides[start] != side, sides[vertex] == side else { return nil }
            var middle: [Int] = []
            while sides[vertex] == side {
                middle.append(vertex)
                vertex = (vertex + 1) % vertices.count
            }
            return Chain(start: start, middle: middle, end: vertex)
        }
    }

    @inlinable
    func between(_ end: Int, _ start: Int) -> [Int] {
        let (from, to) = (ranks[end], ranks[start])
        return from < to ? Array(line[(from + 1)..<to]) : from > to ? line[(to + 1)..<from].reversed() : []
    }

    @inlinable
    func polygon(_ corners: [Int]) -> Polygon<Point<3, Scalar>>? {
        var points: [Point<3, Scalar>] = []
        for corner in corners where points.last != vertices[corner] { points.append(vertices[corner]) }
        while points.count > 1, points.first == points.last { points.removeLast() }
        guard points.count > 2 else { return nil }
        return Polygon(points[0], points[1], points[2], remaining: Array(points[3...]))
    }
}
