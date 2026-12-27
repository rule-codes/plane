import Matrix
import Plane
import Testing

@Suite struct `Plane.Split Tests` {
    typealias Place = Point<3, Double>
    typealias Arrow = Vector<3, Double>
    typealias Loop = Polygon<Place>

    @Test func `The tolerance itself is still on the plane`() throws {
        let plane = try `Plane Tests`.ground()
        #expect(plane.side(of: Place(x: 0, y: 0, z: 0.5), within: 0.5) == .on)
        #expect(plane.side(of: Place(x: 0, y: 0, z: -0.5), within: 0.5) == .on)
        #expect(plane.side(of: Place(x: 0, y: 0, z: 0.5), within: 0.25) == .front)
        #expect(plane.side(of: Place(x: 0, y: 0, z: -0.5), within: 0.25) == .behind)
        #expect(plane.side(of: Place(x: 9, y: 9, z: 0), within: 0) == .on)
    }

    @Test func `A square on both sides gives two rectangles`() throws {
        let square = try `Plane Tests`.flat([(0, -1), (2, -1), (2, 1), (0, 1)])
        let split = try `Plane Tests`.ground().split(square, within: 0)
        #expect(split.front == [try `Plane Tests`.flat([(2, 0), (2, 1), (0, 1), (0, 0)])])
        #expect(split.behind == [try `Plane Tests`.flat([(0, 0), (0, -1), (2, -1), (2, 0)])])
        #expect(split.on.isEmpty)
    }

    @Test func `A loop that touches the plane in a corner stays whole`() throws {
        let above = try `Plane Tests`.flat([(0, 0), (1, 1), (-1, 1)])
        let split = try `Plane Tests`.ground().split(above, within: 0)
        #expect(split.front == [above] && split.behind.isEmpty && split.on.isEmpty)
        let turned = try `Plane Tests`.ground().reversed.split(above, within: 0)
        #expect(turned.behind == [above] && turned.front.isEmpty && turned.on.isEmpty)
    }

    @Test func `A loop that touches the plane along an edge stays whole`() throws {
        let above = try `Plane Tests`.flat([(0, 0), (2, 0), (2, 1), (0, 1)])
        let split = try `Plane Tests`.ground().split(above, within: 0)
        #expect(split.front == [above] && split.behind.isEmpty && split.on.isEmpty)
    }

    @Test func `A loop in the plane is on it, within the tolerance`() throws {
        let loop = try `Plane Tests`.flat([(0, 0.01), (2, -0.01), (2, 0), (0, 0)])
        let split = try `Plane Tests`.ground().split(loop, within: 0.01)
        #expect(split.on == [loop] && split.front.isEmpty && split.behind.isEmpty)
    }

    @Test func `A cut from corner to corner adds no corner`() throws {
        let diamond = try `Plane Tests`.flat([(0, -1), (1, 0), (0, 1), (-1, 0)])
        let split = try `Plane Tests`.ground().split(diamond, within: 0)
        #expect(split.front == [try `Plane Tests`.flat([(1, 0), (0, 1), (-1, 0)])])
        #expect(split.behind == [try `Plane Tests`.flat([(-1, 0), (0, -1), (1, 0)])])
    }

    @Test func `A comb gives one part for each tooth`() throws {
        let comb = try `Plane Tests`.flat([(0, -2), (5, -2), (5, 1), (4, 1), (3, -1), (2, 1), (1, -1), (0, 1)])
        let split = try `Plane Tests`.ground().split(comb, within: 0)
        #expect(split.front.count == 3)
        #expect(split.behind.count == 1)
        #expect(split.front.allSatisfy { `Plane Tests`.turn($0).y < 0 })
    }

    @Test func `Teeth that meet on the plane part there, and the other side keeps that corner`() throws {
        let comb = try `Plane Tests`.flat([(0, -1), (4, -1), (4, 1), (2, 0), (0, 1)])
        let split = try `Plane Tests`.ground().split(comb, within: 0)
        #expect(split.front.count == 2)
        #expect(split.front.contains(try `Plane Tests`.flat([(4, 0), (4, 1), (2, 0)])))
        #expect(split.behind.count == 1)
        #expect(split.behind[0].vertices.contains(Place(x: 2, y: 0, z: 0)))
    }

    @Test func `A corner that hangs down to the plane does not part the loop`() throws {
        let hook = try `Plane Tests`.flat([(0, -1), (1, -1), (1, 2), (3, 0), (4, 3), (0, 3)])
        let split = try `Plane Tests`.ground().split(hook, within: 0)
        #expect(split.front.count == 1)
        #expect(split.front[0].vertices.contains(Place(x: 3, y: 0, z: 0)))
        #expect(split.behind.count == 1)
        #expect(!split.behind[0].vertices.contains(Place(x: 3, y: 0, z: 0)))
    }

    @Test func `A spike without width gives no part, and the loop behind keeps its foot`() throws {
        let spike = try `Plane Tests`.flat([(0, -2), (4, -2), (2, -1), (2, 1), (2, -1)])
        let split = try `Plane Tests`.ground().split(spike, within: 0)
        #expect(split.front.isEmpty && split.on.isEmpty)
        #expect(split.behind == [try `Plane Tests`.flat([(2, 0), (2, -1), (0, -2), (4, -2), (2, -1)])])
    }

    @Test func `A step along the plane gives both sides the corners of the step`() throws {
        let step = try `Plane Tests`.flat([(0, -1), (3, -1), (3, 0), (1, 0), (1, 1), (0, 1)])
        let split = try `Plane Tests`.ground().split(step, within: 0)
        #expect(split.front == [try `Plane Tests`.flat([(1, 0), (1, 1), (0, 1), (0, 0)])])
        #expect(split.behind == [try `Plane Tests`.flat([(0, 0), (0, -1), (3, -1), (3, 0), (1, 0)])])
    }

    @Test func `Two loops that share an edge are cut at the same point`() throws {
        let plane = try Plane(point: Place(x: 0.1, y: 0.2, z: 0.3), normal: Arrow(x: 1, y: 2, z: 3))
        let (low, high) = (Place(x: 0.3, y: -0.7, z: -1.1), Place(x: 0.9, y: 1.3, z: 1.7))
        let left = plane.split(Loop(low, high, Place(x: -4, y: 0, z: 2)), within: 0)
        let right = plane.split(Loop(high, low, Place(x: 4, y: 0, z: 2)), within: 0)
        let shared = Set(left.behind[0].vertices).intersection(right.behind[0].vertices)
        #expect(shared.count == 2 && shared.contains(low))
    }

    @Test(arguments: `Plane Tests`.seeds)
    func `The parts keep their sides and together have the area of the whole`(seed: UInt64) throws {
        var source = `Plane Tests`.Source(state: seed)
        let motion = try source.motion()
        let star = try Self.star(&source, moved: motion)
        let whole = `Plane Tests`.turn(star)
        for _ in (0..<20) {
            let inside = `Plane Tests`.moved(Place(x: source.arrow(within: 1).x, y: 0, z: 0), by: motion)
            let plane = try Plane(point: inside, normal: source.arrow(within: 1))
            let split = plane.split(star, within: 1e-10)
            let parts = split.front + split.behind + split.on
            let sum = parts.reduce(Arrow.zero) { $0 + `Plane Tests`.turn($1) }
            #expect((sum - whole).length < 1e-9)
            #expect(parts.allSatisfy { `Plane Tests`.turn($0).dot(whole) > 0 })
            #expect(split.front.allSatisfy { $0.vertices.allSatisfy { plane.height(of: $0) > -1e-9 } })
            #expect(split.behind.allSatisfy { $0.vertices.allSatisfy { plane.height(of: $0) < 1e-9 } })
        }
    }

    static func star(_ source: inout `Plane Tests`.Source, moved motion: Matrix<4, 4, Double>.Rigid) throws -> Loop {
        let count = Int.random(in: 3...24, using: &source)
        let turns = [(1.0, 0.0), (0, 1), (-1, 0), (0, -1), (1, 0)]
        var corners: [Place] = []
        for index in (0..<count) {
            let radius = Double.random(in: 0.5...4, using: &source)
            let quarters = Double(index) / Double(count) * 4
            let step = Int(quarters)
            let share = quarters - Double(step)
            let (from, to) = (turns[step], turns[step + 1])
            let (x, y) = (from.0 + (to.0 - from.0) * share, from.1 + (to.1 - from.1) * share)
            corners.append(`Plane Tests`.moved(Place(x: x * radius, y: y * radius, z: 0), by: motion))
        }
        return try Loop(vertices: corners)
    }
}
