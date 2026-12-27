public import Point

extension Plane.Cut {
    @usableFromInline
    struct Corner {
        @usableFromInline let place: Point<3, Scalar>
        @usableFromInline let side: Plane.Side
        @usableFromInline var rank = 0

        @inlinable
        init(_ place: Point<3, Scalar>, on side: Plane.Side) {
            self.place = place
            self.side = side
        }
    }
}

extension Plane.Cut.Corner {
    @inlinable
    mutating func ranked(_ rank: Int) -> Point<3, Scalar> {
        self.rank = rank
        return place
    }
}
