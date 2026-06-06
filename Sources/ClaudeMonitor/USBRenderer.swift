import SwiftUI
import CoreImage
import ClaudeMonitorKit

class USBRenderer {
    let driver = USBDisplayDriver()
    var isConnected: Bool { driver.isOpen }

    func start(state: AppState) {
        guard driver.open() else {
            NSLog("USBRenderer: cannot open %@", USBDisplayDriver.portPath)
            return
        }
        driver.screenOn()
        driver.setBrightness(80)
        driver.setOrientation(.portrait)
        renderNow(state: state)
    }

    func stop() {
        driver.screenOff()
        driver.close()
    }

    func renderNow(state: AppState) {
        guard driver.isOpen else { return }

        // Capture config on current thread before going async
        let messagesUsed = state.claudeConfig.messagesUsed
        let messageLimit = state.claudeConfig.messageLimit
        let timeLabel    = state.claudeConfig.timeUntilResetLabel
        let isExpired    = state.claudeConfig.isWindowExpired
        let usagePct     = state.claudeConfig.usagePercent

        // Strong reference — avoids the weak-self-nil issue in Task.detached
        let renderer = self

        DispatchQueue.global(qos: .userInitiated).async {
            let rtkStats = RTKService.fetchStats()
            let commands = RTKService.fetchRecentCommands(limit: 8)

            NSLog("USBRenderer: fetched cmds=%d saved=%d", rtkStats.totalCommands, rtkStats.savedTokens)

            let snapshot = DashboardSnapshot(
                rtkStats:            rtkStats,
                recentCommands:      commands,
                messagesUsed:        messagesUsed,
                messageLimit:        messageLimit,
                timeUntilResetLabel: timeLabel,
                isWindowExpired:     isExpired,
                usagePercent:        usagePct
            )
            DispatchQueue.main.async {
                renderer.renderFrame(snapshot: snapshot)
            }
        }
    }

    @MainActor
    private func renderFrame(snapshot: DashboardSnapshot) {
        NSLog("USBRenderer: renderFrame saved=%d", snapshot.rtkStats.savedTokens)

        let view = CompactDashboardView(snapshot: snapshot, isLandscape: true)
            .frame(width: 480, height: 320)
            .preferredColorScheme(.dark)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 1.0
        renderer.proposedSize = ProposedViewSize(width: 480, height: 320)

        guard let landscape = renderer.cgImage else {
            NSLog("USBRenderer: ImageRenderer returned nil")
            return
        }

        let d = driver
        DispatchQueue.global(qos: .userInitiated).async {
            guard let portrait = Self.rotateCCW90(landscape) else { return }
            d.displayBitmap(x: 0, y: 0, cgImage: portrait)
        }
    }

    private static func rotateCCW90(_ src: CGImage) -> CGImage? {
        var ci = CIImage(cgImage: src)
        ci = ci.transformed(by: CGAffineTransform(rotationAngle: .pi / 2))
        let origin = ci.extent.origin
        ci = ci.transformed(by: CGAffineTransform(translationX: -origin.x, y: -origin.y))
        return CIContext(options: [.useSoftwareRenderer: false]).createCGImage(ci, from: ci.extent)
    }
}
