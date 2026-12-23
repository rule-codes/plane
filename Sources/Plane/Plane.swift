import Matrix
public import Point
public import Vector

@frozen public struct Plane<Scalar: FloatingPoint> {
    public let normal: Vector<3, Scalar>.Unit
    public let offset: Scalar

    @inlinable
    public init(normal: Vector<3, Scalar>.Unit, offset: Scalar) throws(Error) {
        guard offset.isFinite else { throw .nonfinite }
        self.init(validated: normal, offset: offset)
    }

    @usableFromInline
    init(validated normal: Vector<3, Scalar>.Unit, offset: Scalar) {
        self.normal = normal
        self.offset = offset
    }
}

extension Plane: Equatable {}
extension Plane: Hashable {}
extension Plane: Sendable where Scalar: Sendable {}

extension Plane {
    @inlinable
    public init(point: Point<3, Scalar>, normal: Vector<3, Scalar>) throws(Error) {
        let unit: Vector<3, Scalar>.Unit
        do throws(Vector<3, Scalar>.Error) {
            unit = try normal.unit
        } catch {
            switch error {
            case .zero: throw .zeroNormal
            case .nonfinite: throw .nonfinite
            }
        }
        try self.init(normal: unit, offset: unit.vector.dot(point.coordinates))
    }

    public init(_ first: Point<3, Scalar>, _ second: Point<3, Scalar>, _ third: Point<3, Scalar>) throws(Error) {
        let size = try Size([first, second, third])
        let origin = size.reduced(first)
        let (along, across) = (size.reduced(second) - origin, size.reduced(third) - origin)
        let turn = along.cross(across)
        let longest = Swift.max(along.length, across.length, (across - along).length)
        guard longest > .zero, !Size.isRounding(turn.length / longest) else { throw .collinear }
        try self.init(point: first, normal: turn)
    }

    public init(fitting points: [Point<3, Scalar>]) throws(Error) {
        let size = try Size(points)
        let count = Scalar(points.count)
        let places = points.map(size.reduced)
        let rough = places.reduce(.zero, +).map { $0 / count }
        let middle = places.reduce(.zero) { $0 + ($1 - rough) }.map { $0 / count } + rough
        let spokes = places.map { $0 - middle }
        let spread = spokes.reduce(Matrix<3, 3, Scalar>.zero) { $0.triangular(adding: $1) }.singular
        guard !Size.isRounding(spread.values[1] / count.squareRoot()) else { throw .collinear }
        let normal = Vector(spread.directions.rows[2])
        let isReversed = Self.turn(of: spokes).dot(normal) < .zero
        try self.init(point: size.restored(middle), normal: isReversed ? .zero - normal : normal)
    }

    @inlinable
    public var reversed: Self { Self(validated: normal.negated, offset: -offset) }

    @inlinable
    public func height(of point: Point<3, Scalar>) -> Scalar {
        normal.vector.dot(point.coordinates) - offset
    }

    @inlinable
    public func nearest(to point: Point<3, Scalar>) -> Point<3, Scalar> {
        Point(coordinates: point.coordinates - normal.vector.scaled(by: height(of: point)))
    }
}

#if !hasFeature(Embedded)
    extension Plane {
        private enum CodingKeys: String, CodingKey { case normal, offset }
    }

    extension Plane: Encodable where Scalar: Encodable {
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(normal.vector, forKey: .normal)
            try container.encode(offset, forKey: .offset)
        }
    }

    extension Plane: Decodable where Scalar: Decodable {
        public init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            let vector = try values.decode(Vector<3, Scalar>.self, forKey: .normal)
            let offset = try values.decode(Scalar.self, forKey: .offset)
            do throws(Vector<3, Scalar>.Error) {
                let normal = try vector.unit
                guard normal.vector == vector, offset.isFinite else { throw .nonfinite }
                self.init(validated: normal, offset: offset)
            } catch {
                throw DecodingError.dataCorruptedError(
                    forKey: .normal,
                    in: values,
                    debugDescription: "A plane has a normal of length one and a finite offset."
                )
            }
        }
    }
#endif
