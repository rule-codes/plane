import Foundation
import Matrix
import Plane
import Testing

@Suite struct `Plane Tests` {
    typealias Place = Point<3, Double>
    typealias Arrow = Vector<3, Double>
    typealias Loop = Polygon<Place>

    static let seeds: [UInt64] = Array(1...40)

    struct Source: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed = state
            mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            return mixed ^ (mixed >> 31)
        }

        mutating func arrow(within bound: Double) -> Arrow {
            Arrow(InlineArray { _ in Double.random(in: -bound...bound, using: &self) })
        }

        mutating func motion() throws -> Matrix<4, 4, Double>.Rigid {
            let first = try arrow(within: 1).normalized
            let second = try first.cross(arrow(within: 1)).normalized
            let rotation = Matrix<3, 3, Double>(
                rows: [first.components, second.components, first.cross(second).components]
            )
            return try #require(Matrix.Rigid(rotation: rotation, translation: arrow(within: 10), within: 1e-12))
        }
    }

    static func moved(_ point: Place, by motion: Matrix<4, 4, Double>.Rigid) -> Place {
        Place(coordinates: motion.applied(to: point.coordinates))
    }

    static func turn(_ loop: Loop) -> Arrow {
        let origin = loop.vertices[0].coordinates
        let doubled = loop.edges.reduce(Arrow.zero) {
            $0 + ($1.start.coordinates - origin).cross($1.end.coordinates - origin)
        }
        return doubled.scaled(by: 0.5)
    }

    static func flat(_ corners: [(x: Double, z: Double)]) throws -> Loop {
        try Loop(vertices: corners.map { Place(x: $0.x, y: 0, z: $0.z) })
    }

    static func ground() throws -> Plane<Double> { try Plane(normal: .z, offset: 0) }
}

extension `Plane Tests` {
    @Test func `The normal is made one long and the offset is its height above the origin`() throws {
        let plane = try Plane(point: Place(x: 1, y: 7, z: 4), normal: Arrow(x: 0, y: 0, z: 3))
        #expect(plane.normal == .z)
        #expect(plane.offset == 4)
        #expect(plane == (try Plane(normal: .z, offset: 4)))
    }

    @Test func `What states no plane is refused by name`() {
        #expect(throws: Plane<Double>.Error.zeroNormal) { try Plane(point: Place(x: 1, y: 2, z: 3), normal: .zero) }
        #expect(throws: Plane<Double>.Error.nonfinite) {
            try Plane(point: Place(x: 1, y: 2, z: 3), normal: Arrow(x: .infinity, y: 0, z: 0))
        }
        #expect(throws: Plane<Double>.Error.nonfinite) {
            try Plane(point: Place(x: .nan, y: 2, z: 3), normal: Arrow(x: 1, y: 0, z: 0))
        }
        #expect(throws: Plane<Double>.Error.nonfinite) { try Plane<Double>(normal: .x, offset: .infinity) }
    }

    @Test func `The reverse has every height negated`() throws {
        let plane = try Plane(point: Place(x: 1, y: 2, z: 3), normal: Arrow(x: 1, y: 2, z: 2))
        let point = Place(x: -4, y: 0.5, z: 9)
        #expect(plane.reversed.height(of: point) == -plane.height(of: point))
        #expect(plane.reversed.reversed == plane)
    }

    @Test(arguments: seeds)
    func `They stay as they are under a rigid motion`(seed: UInt64) throws {
        var source = Source(state: seed)
        let motion = try source.motion()
        let height = Double.random(in: -5...5, using: &source)
        let foot = Place(x: source.arrow(within: 5).x, y: source.arrow(within: 5).y, z: 0)
        let point = Place(coordinates: foot.coordinates + Arrow(x: 0, y: 0, z: height))
        let plane = try Plane(
            Self.moved(Place(x: 0, y: 0, z: 0), by: motion),
            Self.moved(Place(x: 2, y: 0, z: 0), by: motion),
            Self.moved(Place(x: 0, y: 3, z: 0), by: motion)
        )
        let place = Self.moved(point, by: motion)
        #expect((plane.height(of: place) - height).magnitude < 1e-12)
        #expect(plane.side(of: place, within: 1e-9) == (height > 0 ? .front : .behind))
        #expect(plane.nearest(to: place).distance(to: Self.moved(foot, by: motion)) < 1e-12)
        #expect(plane.side(of: plane.nearest(to: place), within: 1e-12) == .on)
    }

    @Test func `The points turn anticlockwise seen from the front`() throws {
        let plane = try Plane(Place(x: 0, y: 0, z: 2), Place(x: 1, y: 0, z: 2), Place(x: 0, y: 1, z: 2))
        #expect(plane.normal == .z)
        #expect(plane.offset == 2)
    }

    @Test(arguments: seeds)
    func `Points on one line state no plane, wherever the line lies`(seed: UInt64) throws {
        var source = Source(state: seed)
        let motion = try source.motion()
        let places = [0, 0.1, 0.7].map { Self.moved(Place(x: $0, y: 2 * $0, z: 3 * $0), by: motion) }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(places[0], places[1], places[2]) }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(places[0], places[1], places[0]) }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(places[0], places[1], places[1]) }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(places[0], places[0], places[0]) }
    }

    @Test func `Points at the origin state no plane, and points that are not finite neither`() {
        let origin = Place(repeating: 0)
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(origin, origin, origin) }
        for lost in [Place(repeating: .nan), Place(x: 0, y: .infinity, z: 0)] {
            #expect(throws: Plane<Double>.Error.nonfinite) { try Plane(lost, origin, origin) }
            #expect(throws: Plane<Double>.Error.nonfinite) { try Plane(origin, lost, origin) }
            #expect(throws: Plane<Double>.Error.nonfinite) { try Plane(origin, origin, lost) }
        }
    }

    @Test(arguments: [1e-200, 1e-9, 1, 1e9, 1e200])
    func `The size of the points does not matter`(size: Double) throws {
        let plane = try Plane(Place(x: 0, y: 0, z: size), Place(x: size, y: 0, z: size), Place(x: 0, y: size, z: size))
        #expect(plane.normal == .z)
        #expect(plane.offset == size)
    }

    @Test func `Single precision works as double does`() throws {
        let plane = try Plane<Float>(Point(x: 1, y: 0, z: 0), Point(x: 1, y: 1, z: 0), Point(x: 1, y: 0, z: 1))
        #expect(plane.normal == .x)
        #expect(plane.offset == 1)
    }

    @Test(arguments: seeds)
    func `Points on a plane give that plane, facing the side they turn anticlockwise on`(seed: UInt64) throws {
        var source = Source(state: seed)
        let motion = try source.motion()
        let corners: [(Double, Double)] = [(0, 0), (3, -1), (5, 1), (4, 2), (4.5, 4), (1, 3), (-1, 2)]
        let ring = corners.map { Self.moved(Place(x: $0.0, y: $0.1, z: 0), by: motion) }
        let fitted = try Plane(fitting: ring)
        let stated = try Plane(ring[0], ring[2], ring[4])
        #expect(fitted.normal.dot(stated.normal) > 1 - 1e-12)
        #expect((fitted.offset - stated.offset).magnitude < 1e-12)
        #expect((try Plane(fitting: ring.reversed())).normal.dot(stated.normal) < -1 + 1e-12)
    }

    @Test func `Points that miss a plane evenly give the plane between them`() throws {
        let corners = [(0.0, 0.0), (4, 0), (4, 4), (0, 4)]
        let points = corners.enumerated().map { Place(x: $1.0, y: $1.1, z: $0.isMultiple(of: 2) ? 1.1 : 0.9) }
        let plane = try Plane(fitting: points)
        #expect(plane.normal.dot(.z) > 1 - 1e-12)
        #expect((plane.offset - 1).magnitude < 1e-12)
    }

    @Test(arguments: seeds)
    func `No plane turned or moved a little fits better`(seed: UInt64) throws {
        var source = Source(state: seed)
        let points = (0..<12).map { _ in
            Place(coordinates: source.arrow(within: 1) + Arrow(x: 2, y: 3, z: 4))
        }
        let plane = try Plane(fitting: points)
        func miss(_ plane: Plane<Double>) -> Double {
            points.reduce(0) { $0 + plane.height(of: $1) * plane.height(of: $1) }
        }
        let turned = try Plane(
            point: plane.nearest(to: points[0]),
            normal: plane.normal.vector + source.arrow(within: 0.01)
        )
        let raised = try Plane(normal: plane.normal, offset: plane.offset + 0.01)
        #expect(miss(plane) < miss(turned))
        #expect(miss(plane) < miss(raised))
    }

    @Test(arguments: seeds)
    func `Points on one line state no plane, however many`(seed: UInt64) throws {
        var source = Source(state: seed)
        let motion = try source.motion()
        let points = (0..<200).map { _ in
            let share = Double.random(in: -3...3, using: &source)
            return Self.moved(Place(x: share, y: -share, z: 2 * share), by: motion)
        }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(fitting: points) }
    }

    @Test func `Too few points, equal points and points that are not finite are refused`() {
        let point = Place(x: 1, y: 2, z: 3)
        #expect(throws: Plane<Double>.Error.collinear) { try Plane<Double>(fitting: []) }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(fitting: [point]) }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(fitting: [point, Place(repeating: 0)]) }
        #expect(throws: Plane<Double>.Error.collinear) { try Plane(fitting: Array(repeating: point, count: 5)) }
        #expect(throws: Plane<Double>.Error.nonfinite) { try Plane(fitting: [point, Place(repeating: .infinity)]) }
    }

    @Test func `A narrow strip still states a plane`() throws {
        let plane = try Plane(
            fitting: [
                Place(x: 0, y: 0, z: 1), Place(x: 1, y: 0, z: 1),
                Place(x: 1, y: 1e-10, z: 1), Place(x: 0, y: 1e-10, z: 1),
            ]
        )
        #expect(plane.normal.dot(.z) > 1 - 1e-9)
    }

    @Test func `It is written as its normal and offset and read back equal`() throws {
        let plane = try Plane<Double>(normal: .z, offset: 2)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        #expect(String(decoding: try encoder.encode(plane), as: UTF8.self) == #"{"normal":[0,0,1],"offset":2}"#)
        let slanted = try Plane(point: Place(x: 1, y: 2, z: 3), normal: Arrow(x: 0.3, y: -7, z: 2.1))
        #expect(try JSONDecoder().decode(Plane<Double>.self, from: encoder.encode(slanted)) == slanted)
    }

    @Test(arguments: [#"{"normal":[0,0,2],"offset":2}"#, #"{"normal":[0,0,0],"offset":2}"#, #"{"normal":[0,0,1]}"#])
    func `A normal that is not one long, or no offset, is refused`(text: String) {
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(Plane<Double>.self, from: Data(text.utf8)) }
    }
}
