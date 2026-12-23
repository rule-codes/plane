import Point
import Vector

extension Plane {
    struct Size {
        private(set) var largest: Scalar = .zero
    }
}

extension Plane.Size {
    mutating func include(_ point: Point<3, Scalar>) throws(Plane.Error) {
        for index in (0..<3) {
            let coordinate = point.coordinates.components[index]
            guard coordinate.isFinite else { throw .nonfinite }
            largest = Swift.max(largest, coordinate.magnitude)
        }
    }

    func reduced(_ point: Point<3, Scalar>) -> Vector<3, Scalar> {
        point.coordinates.map { Scalar(sign: .plus, exponent: -largest.exponent, significand: $0) }
    }

    func restored(_ vector: Vector<3, Scalar>) -> Point<3, Scalar> {
        Point(coordinates: vector.map { Scalar(sign: .plus, exponent: largest.exponent, significand: $0) })
    }

    static func isRounding(_ spread: Scalar) -> Bool { !(spread > 16 * .ulpOfOne) }
}
