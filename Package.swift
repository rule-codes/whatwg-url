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
            name: "WHATWG URL Form Encoding",
            targets: ["WHATWG URL Form Encoding"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/whatwg-publications", branch: "main"),
        .package(url: "https://github.com/rule-codes/ascii", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4291", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-791", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/unicode-idna", branch: "main"),
    ],
    targets: [

        .target(
            name: "WHATWG URL",
            dependencies: [
                .product(name: "WHATWG", package: "whatwg-publications"),
                .target(name: "WHATWG URL Form Encoding"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 4291", package: "ietf-rfc-4291"),
                .product(name: "IETF RFC 791", package: "ietf-rfc-791"),
                .product(name: "Product Macro", package: "product"),
                .product(name: "Unicode IDNA", package: "unicode-idna"),
            ]
        ),

        .target(
            name: "WHATWG URL Form Encoding",
            dependencies: [
                .product(name: "WHATWG", package: "whatwg-publications"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
            ]
        ),

        .testTarget(
            name: "WHATWG URL Form Encoding Tests",
            dependencies: [
                .target(name: "WHATWG URL Form Encoding"),
                .product(name: "Byte", package: "byte"),
            ]
        ),
        .testTarget(
            name: "WHATWG URL Tests",
            dependencies: [
                .target(name: "WHATWG URL"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 4291", package: "ietf-rfc-4291"),
                .product(name: "IETF RFC 791", package: "ietf-rfc-791"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Unicode IDNA", package: "unicode-idna"),
            ],
            exclude: ["Fixtures"]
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
