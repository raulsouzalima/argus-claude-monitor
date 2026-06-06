import AppKit

struct DisplayService {
    static var usbMonitorScreen: NSScreen? {
        NSScreen.screens.first { screen in
            let name = screen.localizedName.lowercased()
            return name.contains("usbmonitor") || name.contains("usb monitor") || name.contains("usb35")
        }
    }

    static var isUSBMonitorConnected: Bool { usbMonitorScreen != nil }

    static var allScreenNames: [String] {
        NSScreen.screens.map(\.localizedName)
    }
}
