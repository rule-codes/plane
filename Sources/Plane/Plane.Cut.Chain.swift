extension Plane.Cut {
    @usableFromInline
    struct Chain {
        @usableFromInline let start: Int
        @usableFromInline let middle: [Int]
        @usableFromInline let end: Int

        @inlinable
        init(start: Int, middle: [Int], end: Int) {
            self.start = start
            self.middle = middle
            self.end = end
        }
    }
}
