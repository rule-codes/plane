import Point
import Vector

extension Plane {
    struct Size {
        let exponent: Scalar.Exponent

        init(_ points: [Point<3, Scalar>]) throws(Plane.Error) {
            var largest: Scalar = .zero
            for point in points {
                for index in (0..<3) {
                    let coordinate = point.coordinates.components[index]
                    guard coordinate.isFinite else { throw .nonfinite }
                    largest = Swift.max(largest, coordinate.magnitude)
                }
            }
            guard largest > .zero else { throw .collinear }
            self.exponent = largest.exponent
        }
    }
}

extension Plane.Size {
    func reduced(_ point: Point<3, Scalar>) -> Vector<3, Scalar> {
        point.coordinates.map { Scalar(sign: .plus, exponent: -exponent, significand: $0) }
    }

    func restored(_ vector: Vector<3, Scalar>) -> Point<3, Scalar> {
        Point(coordinates: vector.map { Scalar(sign: .plus, exponent: exponent, significand: $0) })
    }

    static func isRounding(_ spread: Scalar) -> Bool { !(spread > 16 * .ulpOfOne) }
}
