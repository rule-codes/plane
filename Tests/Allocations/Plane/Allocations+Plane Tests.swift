#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Plane
    import Testing

    extension Allocations {
        @Test
        func `Plane counted by hand`() throws {
            let plane = try Plane<Swift.Double>(normal: .z, offset: 0)
            let point = Point<3, Swift.Double>(x: 1, y: 2, z: 3)
            Self.record("Plane.init(normal:offset:)", expected: 0) {
                do throws(Plane<Swift.Double>.Error) { Benchmark.consume(try Plane<Swift.Double>(normal: .x, offset: 1)) } catch {}
            }
            Self.record("Plane.init(point:normal:)", expected: 0) {
                do throws(Plane<Swift.Double>.Error) {
                    Benchmark.consume(try Plane(point: point, normal: Vector(x: 3, y: 4, z: 0)))
                } catch {}
            }
            Self.record("Plane.==(_:_:)", expected: 0) { Benchmark.consume(plane == plane.reversed) }
            Self.record("Plane.hash(into:)", expected: 0) {
                var hasher = Hasher()
                plane.hash(into: &hasher)
                Benchmark.consume(hasher.finalize())
            }
            Self.record("Plane.reversed", expected: 0) { Benchmark.consume(plane.reversed) }
            Self.record("Plane.height(of:)", expected: 0) { Benchmark.consume(plane.height(of: point)) }
            Self.record("Plane.nearest(to:)", expected: 0) { Benchmark.consume(plane.nearest(to: point)) }
            Self.record("Plane.side(of:within:)", expected: 0) { Benchmark.consume(plane.side(of: point, within: 0.5)) }
        }
    }
#endif
