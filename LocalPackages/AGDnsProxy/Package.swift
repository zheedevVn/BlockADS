// swift-tools-version:5.9
import PackageDescription

let package = Package(
  name: "AGDnsProxy",
  platforms: [
    .iOS("15.0"), .macOS("12.0")
  ],
  products: [
    .library(name: "AGDnsProxy", targets: ["AGDnsProxy"]),
  ],
  targets: [
    .binaryTarget(
      name: "AGDnsProxy",
      path: "AGDnsProxy.xcframework"
    ),
  ]
)
