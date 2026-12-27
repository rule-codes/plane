public import Point
public import Vector

extension Plane {
    @usableFromInline
    struct Size {
        @usableFromInline var largest: Scalar = .zero

        @inlinable
        init() {}
    }
}

extension Plane.Size {
    @inlinable
    mutating func include(_ point: Point<3, Scalar>) throws(Plane.Error) {
        for index in (0..<3) {
            let coordinate = point.coordinates.components[index]
            guard coordinate.isFinite else { throw .nonfinite }
            largest = Swift.max(largest, coordinate.magnitude)
        }
    }

    @inlinable
    func reduced(_ point: Point<3, Scalar>) -> Vector<3, Scalar> {
        let scale = largest / largest.significand
        return point.coordinates.map { $0 / scale }
    }

    @inlinable
    func restored(_ vector: Vector<3, Scalar>) -> Point<3, Scalar> {
        Point(coordinates: vector.map { Scalar(sign: .plus, exponent: largest.exponent, significand: $0) })
    }

    @inlinable
    static func isRounding(_ spread: Scalar) -> Bool { !(spread > 16 * .ulpOfOne) }
}
