// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "whatwg-url",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [

        .library(
            name: "WHATWG URL",
            targets: ["WHATWG URL"]
        ),

        .library(
            name: "WHATWG Form URL Encoded",
            targets: ["WHATWG Form URL Encoded"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/whatwg", branch: "main"),
        .package(url: "https://github.com/rule-codes/ascii", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4291", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5952", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-791", branch: "main", traits: ["Coder"]),
        .package(
            url: "https://github.com/rule-codes/domain-standard",
            branch: "main"
        ),
    ],
    targets: [

        .target(
            name: "WHATWG URL",
            dependencies: [
                .product(name: "WHATWG", package: "whatwg"),
                .target(name: "WHATWG Form URL Encoded"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Domain Standard", package: "domain-standard"),
                .product(name: "RFC 4291", package: "ietf-rfc-4291"),
                .product(name: "RFC 5952", package: "ietf-rfc-5952"),
                .product(name: "RFC 791", package: "ietf-rfc-791"),
            ]
        ),

        .target(
            name: "WHATWG Form URL Encoded",
            dependencies: [
                .product(name: "WHATWG", package: "whatwg"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
            ]
        ),

        .testTarget(
            name: "WHATWG Form URL Encoded Tests",
            dependencies: [
                .target(name: "WHATWG Form URL Encoded"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
            ]
        ),
        .testTarget(
            name: "WHATWG URL Tests",
            dependencies: [
                .target(name: "WHATWG URL"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Domain Standard", package: "domain-standard"),
                .product(name: "RFC 4291", package: "ietf-rfc-4291"),
                .product(name: "RFC 791", package: "ietf-rfc-791"),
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
