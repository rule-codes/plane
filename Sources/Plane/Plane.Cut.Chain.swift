public import Point

extension Plane.Cut {
    @usableFromInline
    struct Chain {
        @usableFromInline let start: Corner
        @usableFromInline let middle: [Point<3, Scalar>]
        @usableFromInline let end: Corner
        @usableFromInline var next = (rank: 0, chain: 0)
        @usableFromInline var isOpen = true

        @inlinable
        init(start: Corner, middle: [Point<3, Scalar>], end: Corner) {
            self.start = start
            self.middle = middle
            self.end = end
        }
    }
}

extension Plane.Cut.Chain {
    @inlinable
    mutating func close(into points: inout [Point<3, Scalar>]) -> (end: Int, next: (rank: Int, chain: Int))? {
        guard isOpen else { return nil }
        isOpen = false
        if points.isEmpty { points.reserveCapacity(middle.count + 4) }
        Plane.Cut.append(start.place, to: &points)
        for place in middle { Plane.Cut.append(place, to: &points) }
        Plane.Cut.append(end.place, to: &points)
        return (end.rank, next)
    }
}
