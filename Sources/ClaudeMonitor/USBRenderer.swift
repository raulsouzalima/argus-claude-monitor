import SwiftUI
import ClaudeMonitorKit

// Renders CompactDashboardView to a CGImage and sends it to the USB display.
class USBRenderer {
    let driver = USBDisplayDriver()
    private var renderTask: Task<Void, Never>?

    var isConnected: Bool { driver.isOpen }

    func start(state: AppState) {
        guard driver.open() else {
            print("USBRenderer: display not available")
            return
        }
        driver.screenOn()
        driver.setBrightness(80)
        driver.setOrientation(.portrait)

        // Render first frame immediately (data is already loaded at this point)
        renderNow(state: state)

        // Then re-render every 30s via the AppState refresh cycle
    }

    func renderNow(state: AppState) {
        guard driver.isOpen else { return }
        Task { @MainActor in
            self.renderFrame(state: state)
        }
    }

    func stop() {
        renderTask?.cancel()
        driver.screenOff()
        driver.close()
    }

    @MainActor
    private func renderFrame(state: AppState) {
        let w = driver.width, h = driver.height
        let view = CompactDashboardView()
            .environmentObject(state)
            .frame(width: CGFloat(w), height: CGFloat(h))
            .preferredColorScheme(.dark)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 1.0
        renderer.proposedSize = ProposedViewSize(width: CGFloat(w), height: CGFloat(h))

        guard let cgImage = renderer.cgImage else {
            print("USBRenderer: failed to render frame")
            return
        }

        let capturedDriver = driver
        let capturedImage  = cgImage
        Task.detached(priority: .userInitiated) {
            capturedDriver.displayBitmap(x: 0, y: 0, cgImage: capturedImage)
        }
    }
}
