import ClaudeMonitorKit
import CoreImage
import SwiftUI

class USBRenderer {
    let driver = USBDisplayDriver()
    var isConnected: Bool { driver.isOpen }

    // All frame builds + serial-port writes go through this one queue so two
    // refreshes can never interleave bytes on the device (which corrupts the image).
    private let frameQueue = DispatchQueue(label: "claude-monitor.usb-frame")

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
        // Capture published values on the main thread, then do everything else serially.
        let usage = state.claudeUsage
        let models = state.modelUsage
        frameQueue.async { [self] in
            let rtkStats = RTKService.fetchStats()
            let snapshot = DashboardSnapshot(rtkStats: rtkStats, usage: usage, modelUsage: models)

            // ImageRenderer must run on the main thread.
            var image: CGImage?
            DispatchQueue.main.sync {
                image = renderImage(snapshot: snapshot)
            }
            guard let landscape = image,
                  let portrait = Self.rotateCCW90(landscape) else { return }

            // Still on frameQueue → this write can't overlap another frame's write.
            driver.displayBitmap(x: 0, y: 0, cgImage: portrait)
        }
    }

    @MainActor
    private func renderImage(snapshot: DashboardSnapshot) -> CGImage? {
        let view = CompactDashboardView(snapshot: snapshot, isLandscape: true)
            .frame(width: 480, height: 320)
            .preferredColorScheme(.dark)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1.0
        renderer.proposedSize = ProposedViewSize(width: 480, height: 320)
        return renderer.cgImage
    }

    private static func rotateCCW90(_ src: CGImage) -> CGImage? {
        var ci = CIImage(cgImage: src)
        ci = ci.transformed(by: CGAffineTransform(rotationAngle: .pi / 2))
        let origin = ci.extent.origin
        ci = ci.transformed(by: CGAffineTransform(translationX: -origin.x, y: -origin.y))
        return CIContext(options: [.useSoftwareRenderer: false]).createCGImage(ci, from: ci.extent)
    }
}
