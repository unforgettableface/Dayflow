// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "IntentionalMacPreview", platforms: [.macOS(.v14)],
  products: [.executable(name: "IntentionalMac", targets: ["IntentionalMac"])],
  targets: [.target(name: "IntentionalMacCore"), .executableTarget(name: "IntentionalMac", dependencies:["IntentionalMacCore"]), .testTarget(name:"IntentionalMacCoreTests", dependencies:["IntentionalMacCore"])])
