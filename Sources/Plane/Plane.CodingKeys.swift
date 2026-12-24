#if !hasFeature(Embedded)
    extension Plane {
        @usableFromInline
        enum CodingKeys: String, CodingKey { case normal, offset }
    }
#endif
