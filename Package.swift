// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "pbxaudit",
    targets: [
        .target(name: "PbxAuditCore"),
        .executableTarget(name: "pbxaudit", dependencies: ["PbxAuditCore"]),
        .testTarget(name: "PbxAuditCoreTests", dependencies: ["PbxAuditCore"]),
    ]
)
