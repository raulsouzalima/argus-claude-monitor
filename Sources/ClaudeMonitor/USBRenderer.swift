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
        // Capture the latest already-fetched usage; re-read RTK stats off the main thread.
        let usage = state.claudeUsage
        let renderer = self
        DispatchQueue.global(qos: .userInitiated).async {
            let rtkStats = RTKService.fetchStats()
            let snapshot = DashboardSnapshot(rtkStats: rtkStats, usage: usage)
            DispatchQueue.main.async {
                renderer.renderFrame(snapshot: snapshot)
            }
        }
    }

    @MainActor
    private func renderFrame(snapshot: DashboardSnapshot) {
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
