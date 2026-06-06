// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ClaudeMonitor",
    platforms: [.macOS(.v13)],
    targets: [
        // Pure business logic: Models + Services (no UI, no side effects)
        .target(
            name: "ClaudeMonitorKit",
            path: "Sources/ClaudeMonitorKit",
            linkerSettings: [.linkedLibrary("sqlite3")]
        ),
        // App: entry point + SwiftUI views + AppDelegate + AppState
        .executableTarget(
            name: "ClaudeMonitor",
            dependencies: ["ClaudeMonitorKit"],
            path: "Sources/ClaudeMonitor"
        ),
        // Unit + integration tests — requires Xcode (not Command Line Tools alone)
        // Run with: swift test  (from Xcode toolchain)
        // XCUITest scheme lives in Xcode: open Package.swift → Product → Test
        .testTarget(
            name: "ClaudeMonitorTests",
            dependencies: ["ClaudeMonitorKit"],
            path: "Tests/ClaudeMonitorTests",
            linkerSettings: [.linkedLibrary("sqlite3")]
        ),
    ]
)
