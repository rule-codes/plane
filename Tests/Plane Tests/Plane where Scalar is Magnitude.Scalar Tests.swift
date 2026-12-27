import Plane
import Testing

@Suite struct `Plane where Scalar is Magnitude.Scalar Tests` {
    typealias Place = Point<3, Double>
    typealias Arrow = Vector<3, Double>
    typealias Straight = Line<Place, Arrow>
    typealias Half = Ray<Place, Arrow>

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

        mutating func place() -> Place { Place(coordinates: arrow(within: 5)) }

        mutating func plane() throws -> Plane<Double> { try Plane(point: place(), normal: arrow(within: 1)) }
    }

    struct Motion {
        let rows: (Arrow, Arrow, Arrow)
        let shift: Arrow

        init(_ source: inout Source) throws {
            let first = try source.arrow(within: 1).normalized
            let second = try first.cross(source.arrow(within: 1)).normalized
            rows = (first, second, first.cross(second))
            shift = source.arrow(within: 10)
        }

        func turned(_ arrow: Arrow) -> Arrow {
            Arrow(x: rows.0.dot(arrow), y: rows.1.dot(arrow), z: rows.2.dot(arrow))
        }

        func moved(_ place: Place) -> Place {
            Place(coordinates: turned(place.coordinates) + shift)
        }

        func moved(_ plane: Plane<Double>) throws -> Plane<Double> {
            let on = Place(coordinates: plane.normal.vector.scaled(by: plane.offset))
            return try Plane(point: moved(on), normal: turned(plane.normal.vector))
        }
    }

    static let seeds: [UInt64] = Array(1...200)

    static func ground() throws -> Plane<Double> { try Plane(normal: .z, offset: 0) }

    static func close(_ first: Place, _ second: Place) -> Bool {
        (first.coordinates - second.coordinates).length < 1e-7
    }

    static func shared(_ meeting: Plane<Double>.Meeting) -> Place? {
        if case .point(let place) = meeting { place } else { nil }
    }
}

extension `Plane where Scalar is Magnitude.Scalar Tests` {
    @Test(arguments: seeds)
    func `A line, a ray and a segment meet a plane at a point that moves with them`(seed: UInt64) throws {
        var source = Source(state: seed)
        let plane = try source.plane()
        let (start, end) = (source.place(), source.place())
        let along = end.coordinates - start.coordinates
        let motion = try Motion(&source)
        let line = try Straight(point: start, direction: along)
        let point = try #require(Self.shared(plane.meeting(line, within: 1e-9)))
        #expect(abs(plane.height(of: point)) < 1e-7)
        #expect((point.coordinates - start.coordinates).cross(along).length < 1e-6 * (1 + along.length))
        let share = (point.coordinates - start.coordinates).dot(along) / along.dot(along)
        let ray = try Half(origin: start, direction: along)
        #expect((Self.shared(plane.meeting(ray, within: 1e-9)) != nil) == (share >= 0))
        let segment = Segment(start: start, end: end)
        #expect((Self.shared(plane.meeting(segment, within: 1e-9)) != nil) == (share >= 0 && share <= 1))
        let turned = try Straight(point: motion.moved(start), direction: motion.turned(along))
        let moved = try #require(Self.shared(try motion.moved(plane).meeting(turned, within: 1e-9)))
        #expect(Self.close(moved, motion.moved(point)))
    }

    @Test(arguments: seeds)
    func `Lines in a plane and beside it are told apart after a motion`(seed: UInt64) throws {
        var source = Source(state: seed)
        let motion = try Motion(&source)
        let ground = try motion.moved(Self.ground())
        let along = motion.turned(Arrow(x: 1, y: 2, z: 0))
        let on = motion.moved(Place(x: 3, y: 1, z: 0))
        let above = motion.moved(Place(x: 3, y: 1, z: 2))
        #expect(try ground.meeting(Straight(point: on, direction: along), within: 1e-9) == .contained)
        #expect(try ground.meeting(Straight(point: above, direction: along), within: 1e-9) == .parallel)
        #expect(try ground.meeting(Half(origin: on, direction: along), within: 1e-9) == .contained)
        #expect(try ground.meeting(Half(origin: above, direction: along), within: 1e-9) == .parallel)
        let beside = Segment(start: above, end: Place(coordinates: above.coordinates + along))
        #expect(ground.meeting(beside, within: 1e-9) == .parallel)
    }

    @Test func `Touching ends and empty segments are answered`() throws {
        let ground = try Self.ground()
        let (on, above) = (Place(x: 1, y: 0, z: 0), Place(x: 1, y: 0, z: 2))
        #expect(ground.meeting(Segment(start: above, end: on), within: 1e-9) == .point(on))
        #expect(ground.meeting(Segment(start: on, end: above), within: 1e-9) == .point(on))
        #expect(ground.meeting(Segment(start: on, end: on), within: 1e-9) == .contained)
        #expect(ground.meeting(Segment(start: above, end: above), within: 1e-9) == .parallel)
        #expect(ground.meeting(try Half(origin: on, direction: Arrow(x: 0, y: 0, z: 1)), within: 1e-9) == .point(on))
        #expect(ground.meeting(try Half(origin: above, direction: Arrow(x: 0, y: 0, z: 1)), within: 1e-9) == .beyond)
    }

    @Test func `A slope of sixteen roundings counts as none, and one of thirty-two as a slope`() throws {
        let ground = try Self.ground()
        let on = Place(x: 1, y: 0, z: 0)
        let (level, rising) = (Arrow(x: 1, y: 0, z: 0x1p-48), Arrow(x: 1, y: 0, z: 0x1p-47))
        #expect(try ground.meeting(Straight(point: on, direction: level), within: 0) == .contained)
        #expect(try ground.meeting(Straight(point: on, direction: rising), within: 0) == .point(on))
        let flat = try Plane(point: on, normal: Arrow(x: 0, y: 0x1p-48, z: 1))
        let tilted = try Plane(point: on, normal: Arrow(x: 0, y: 0x1p-47, z: 1))
        #expect(ground.junction(with: flat, within: 0) == .coinciding)
        guard case .line(let line) = ground.junction(with: tilted, within: 0) else {
            Issue.record("The tilted plane shares a line with the ground")
            return
        }
        #expect(line.point == Place(x: 0, y: 0, z: 0))
        #expect(line.direction == Arrow(x: -0x1p-47, y: 0, z: 0))
    }

    @Test func `A shared line equals no other junction`() throws {
        let line = try Self.ground().junction(with: Plane(normal: .x, offset: 0), within: 0)
        #expect(line != .parallel)
        #expect(line != .coinciding)
        #expect(Plane<Double>.Junction.parallel != .coinciding)
    }

    @Test func `A meeting at a point equals no other meeting`() {
        let point = Plane<Double>.Meeting.point(Place(x: 1, y: 0, z: 0))
        #expect(point != .contained)
        #expect(point != .point(Place(x: 2, y: 0, z: 0)))
        #expect(Plane<Double>.Meeting.parallel != .beyond)
    }

    @Test(arguments: seeds)
    func `The line two planes share lies in both, also after a motion`(seed: UInt64) throws {
        var source = Source(state: seed)
        let (first, second) = (try source.plane(), try source.plane())
        let motion = try Motion(&source)
        for pair in [(first, second), (try motion.moved(first), try motion.moved(second))] {
            guard case .line(let line) = pair.0.junction(with: pair.1, within: 1e-9) else {
                Issue.record("Random planes are not parallel")
                return
            }
            for reach in [-2.0, 0, 3] {
                let point = Place(coordinates: line.point.coordinates + line.direction.scaled(by: reach))
                #expect(abs(pair.0.height(of: point)) < 1e-6)
                #expect(abs(pair.1.height(of: point)) < 1e-6)
            }
        }
    }

    @Test(arguments: seeds)
    func `Parallel and coinciding planes are told apart after a motion`(seed: UInt64) throws {
        var source = Source(state: seed)
        let plane = try source.plane()
        let motion = try Motion(&source)
        let moved = try motion.moved(plane)
        #expect(moved.junction(with: moved.reversed, within: 1e-9) == .coinciding)
        let shifted = try Plane(normal: plane.normal, offset: plane.offset + 1)
        #expect(try moved.junction(with: motion.moved(shifted), within: 1e-9) == .parallel)
    }

    @Test(arguments: seeds)
    func `A box stands on the side that its corners stand on`(seed: UInt64) throws {
        var source = Source(state: seed)
        let plane = try source.plane()
        let box = Bounding.Box(around: source.arrow(within: 5), source.arrow(within: 5))
        var heights: [Double] = []
        for corner in 0..<8 {
            let place = Arrow(InlineArray { corner >> $0 & 1 == 0 ? box.lower.components[$0] : box.upper.components[$0] })
            heights.append(plane.height(of: Place(coordinates: place)))
        }
        let isAhead = heights.contains { $0 > 1e-9 }
        let isBehind = heights.contains { $0 < -1e-9 }
        let expected: Plane<Double>.Position = isAhead ? (isBehind ? .across : .front) : (isBehind ? .behind : .on)
        #expect(plane.position(of: box, within: 1e-9) == expected)
    }

    @Test func `Planes and what they give can be told apart in a set`() throws {
        let ground = try Self.ground()
        let raised = try Plane<Double>(normal: .z, offset: 1)
        let wall = try Plane<Double>(normal: .x, offset: 0)
        #expect(Set([ground, ground, raised]).count == 2)
        let line = ground.junction(with: wall, within: 1e-9)
        #expect(Set([line, line, .parallel, .coinciding, .parallel]).count == 3)
        let point = Plane<Double>.Meeting.point(Place(x: 1, y: 0, z: 0))
        #expect(Set([point, point, .contained, .parallel, .beyond, .beyond]).count == 4)
        let above = Polygon(Place(x: 0, y: 0, z: 1), Place(x: 1, y: 0, z: 1), Place(x: 0, y: 1, z: 1))
        let split = ground.split(above, within: 0)
        #expect(Set([split, ground.split(above, within: 0), raised.split(above, within: 0)]).count == 2)
    }

    @Test func `A touching box is on the side of its rest and a flat one is on`() throws {
        let ground = try Self.ground()
        let touching = Bounding.Box(lower: Arrow(x: 0, y: 0, z: 0), upper: Arrow(x: 1, y: 1, z: 1))
        let flat = Bounding.Box(lower: Arrow(x: 0, y: 0, z: 0), upper: Arrow(x: 1, y: 1, z: 0))
        #expect(ground.position(of: touching, within: 1e-9) == .front)
        #expect(ground.reversed.position(of: touching, within: 1e-9) == .behind)
        #expect(ground.position(of: flat, within: 1e-9) == .on)
    }
}
