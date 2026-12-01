// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "division",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "Division", targets: ["Division"]),

        .library(name: "Division Foundation Integration", targets: ["Division Foundation Integration"]),
        .library(name: "Division Test Support", targets: ["Division Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/rounding", branch: "main"),
        .package(url: "https://github.com/rule-codes/addition", branch: "main"),
        .package(url: "https://github.com/rule-codes/subtraction", branch: "main"),
        .package(url: "https://github.com/rule-codes/polarity", branch: "main"),
    ],
    targets: [
        .target(
            name: "Division",
            dependencies: [
                .product(name: "Rounding", package: "rounding"),
                .product(name: "Addition", package: "addition"),
                .product(name: "Subtraction", package: "subtraction"),
                .product(name: "Polarity", package: "polarity"),
            ],
            path: "Sources/Division"
        ),

        .target(
            name: "Division Foundation Integration",
            dependencies: [
                .target(name: "Division")
            ],
            path: "Sources/Division Foundation Integration"
        ),
        .target(
            name: "Division Test Support",
            dependencies: [
                .target(name: "Division")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Division Tests",
            dependencies: [
                .target(name: "Division"),
                .product(name: "Addition", package: "addition"),
                .product(name: "Subtraction", package: "subtraction"),
                .product(name: "Polarity", package: "polarity"),
                .target(name: "Division Test Support"),
            ],
            path: "Tests/Division Tests"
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
