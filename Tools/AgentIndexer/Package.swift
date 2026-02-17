// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "AgentIndexer",
  platforms: [.macOS(.v14)],
  products: [
    .executable(name: "agent-index", targets: ["AgentIndexerCLI"])
  ],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
    .package(url: "https://github.com/swiftlang/swift-syntax", from: "600.0.0"),
    .package(url: "https://github.com/swiftlang/indexstore-db", from: "0.0.0")
  ],
  targets: [
    .executableTarget(
      name: "AgentIndexerCLI",
      dependencies: ["AgentIndexerLib"]
    ),
    .target(
      name: "AgentIndexerLib",
      dependencies: [
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "SwiftSyntax", package: "swift-syntax"),
        .product(name: "SwiftParser", package: "swift-syntax"),
        .product(name: "IndexStoreDB", package: "indexstore-db")
      ]
    )
  ]
)
