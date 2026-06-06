import SwiftUI
import ClaudeMonitorKit

class USBRenderer {
    let driver = USBDisplayDriver()

    var isConnected: Bool { driver.isOpen }

    func start(state: AppState) {
        guard driver.open() else {
            print("USBRenderer: display not available at \(USBDisplayDriver.portPath)")
            return
        }
        driver.screenOn()
        driver.setBrightness(80)
        driver.setOrientation(.landscape)   // USB35INCHIPSV2 is mounted landscape
        renderNow(state: state)
    }

    func renderNow(state: AppState) {
        guard driver.isOpen else { return }
        // Snapshot data NOW on whatever thread we're on (values are plain structs/ints)
        let snapshot = DashboardSnapshot.from(state)
        print("USBRenderer: rendering — saved=\(snapshot.rtkStats.savedTokens) cmds=\(snapshot.rtkStats.totalCommands)")
        Task { @MainActor in
            self.renderFrame(snapshot: snapshot)
        }
    }

    func stop() {
        driver.screenOff()
        driver.close()
    }

    @MainActor
    private func renderFrame(snapshot: DashboardSnapshot) {
        // Landscape: display rotates to 480×320
        let (w, h) = driver.orientation == .landscape
            ? (driver.height, driver.width)   // 480×320
            : (driver.width,  driver.height)  // 320×480

        let isLandscape = driver.orientation == .landscape || driver.orientation == .landscapeFlipped
        let view = CompactDashboardView(snapshot: snapshot, isLandscape: isLandscape)
            .frame(width: CGFloat(w), height: CGFloat(h))
            .preferredColorScheme(.dark)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 1.0
        renderer.proposedSize = ProposedViewSize(width: CGFloat(w), height: CGFloat(h))

        guard let cgImage = renderer.cgImage else {
            print("USBRenderer: ImageRenderer produced nil")
            return
        }
        print("USBRenderer: frame \(cgImage.width)×\(cgImage.height) → sending to display")

        let d = driver, img = cgImage
        Task.detached(priority: .userInitiated) { d.displayBitmap(x: 0, y: 0, cgImage: img) }
    }
}
