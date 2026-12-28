// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "plane",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [.library(name: "Plane", targets: ["Plane"])],
    dependencies: [
        .package(url: "https://github.com/rule-codes/bounding", branch: "main"),
        .package(url: "https://github.com/rule-codes/line", branch: "main", traits: ["Point"]),
        .package(url: "https://github.com/rule-codes/magnitude", branch: "main"),
        .package(url: "https://github.com/rule-codes/matrix", branch: "main"),
        .package(url: "https://github.com/rule-codes/point", branch: "main"),
        .package(url: "https://github.com/rule-codes/polygon", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(url: "https://github.com/rule-codes/ray", branch: "main", traits: ["Point"]),
        .package(url: "https://github.com/rule-codes/segment", branch: "main", traits: ["Point"]),
        .package(url: "https://github.com/rule-codes/vector", branch: "main"),
    ],
    targets: [
        .target(
            name: "Plane",
            dependencies: [
                .product(name: "Bounding", package: "bounding"),
                .product(name: "Line", package: "line"),
                .product(name: "Magnitude", package: "magnitude"),
                .product(name: "Matrix", package: "matrix"),
                .product(name: "Point", package: "point"),
                .product(name: "Polygon", package: "polygon"),
                .product(name: "Ray", package: "ray"),
                .product(name: "Segment", package: "segment"),
                .product(name: "Vector", package: "vector"),
            ]
        ),
        .testTarget(
            name: "Plane Tests",
            dependencies: [
                .target(name: "Plane"),
                .product(name: "Matrix", package: "matrix"),
                .product(name: "Random", package: "random"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
