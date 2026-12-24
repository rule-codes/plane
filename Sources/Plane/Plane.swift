public import Matrix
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

    @inlinable
    init(validated normal: Vector<3, Scalar>.Unit, offset: Scalar) {
        self.normal = normal
        self.offset = offset
    }
}

extension Plane: Equatable {
    @inlinable
    @inline(__always)
    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.normal == rhs.normal && lhs.offset == rhs.offset }
}

extension Plane: Hashable {
    @inlinable
    public func hash(into hasher: inout Hasher) {
        hasher.combine(normal)
        hasher.combine(offset)
    }
}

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

    @inlinable
    public init(_ first: Point<3, Scalar>, _ second: Point<3, Scalar>, _ third: Point<3, Scalar>) throws(Error) {
        var size = Size()
        try size.include(first)
        try size.include(second)
        try size.include(third)
        guard size.largest > .zero else { throw .collinear }
        let origin = size.reduced(first)
        let (along, across) = (size.reduced(second) - origin, size.reduced(third) - origin)
        let turn = along.cross(across)
        let longest = Swift.max(along.length, across.length, (across - along).length)
        guard longest > .zero, !Size.isRounding(turn.length / longest) else { throw .collinear }
        try self.init(point: first, normal: turn)
    }

    @inlinable
    public init(fitting points: [Point<3, Scalar>]) throws(Error) {
        var bounds = Size()
        for point in points { try bounds.include(point) }
        let size = bounds
        guard size.largest > .zero else { throw .collinear }
        let count = Scalar(points.count)
        var sum = Vector<3, Scalar>.zero
        for point in points { sum += size.reduced(point) }
        let rough = sum.map { $0 / count }
        var rest = Vector<3, Scalar>.zero
        for point in points { rest += size.reduced(point) - rough }
        let middle = rest.map { $0 / count } + rough
        var triangle = Matrix<3, 3, Scalar>.zero
        for point in points { triangle = triangle.triangular(adding: size.reduced(point) - middle) }
        let spread = triangle.singular
        guard !Size.isRounding(spread.values[1] / count.squareRoot()) else { throw .collinear }
        let normal = Vector(spread.directions.rows[2])
        let isReversed = Self.turn(of: points) { size.reduced($0) - middle }.dot(normal) < .zero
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
    extension Plane: Encodable where Scalar: Encodable {
        @inlinable
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(normal.vector, forKey: .normal)
            try container.encode(offset, forKey: .offset)
        }
    }

    extension Plane: Decodable where Scalar: Decodable {
        @inlinable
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
