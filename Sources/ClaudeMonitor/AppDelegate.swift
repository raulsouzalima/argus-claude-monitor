import ClaudeMonitorKit
import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?
    let appState = AppState()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        createWindow()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func createWindow() {
        let targetScreen = DisplayService.usbMonitorScreen ?? NSScreen.main
        let frame = targetScreen?.frame ?? NSRect(x: 0, y: 0, width: 1200, height: 800)

        let contentView = ContentView()
            .environmentObject(appState)
            .preferredColorScheme(.dark)

        window = NSWindow(
            contentRect: frame,
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window?.title = "Claude Monitor"
        window?.titlebarAppearsTransparent = true
        window?.titleVisibility = .hidden
        window?.backgroundColor = .black
        window?.contentView = NSHostingView(rootView: contentView)
        window?.setFrame(frame, display: true)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        appState.startRefreshing()
    }

    @objc func screensChanged() {
        guard let window else { return }
        if let usbScreen = DisplayService.usbMonitorScreen {
            window.setFrame(usbScreen.frame, display: true, animate: true)
        }
        appState.refreshDisplayStatus()
    }
}
