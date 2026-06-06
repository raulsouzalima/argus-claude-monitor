import AppKit

struct DisplayService {
    static func isUSBMonitorName(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.contains("usbmonitor") || lower.contains("usb monitor") || lower.contains("usb35")
    }

    static var usbMonitorScreen: NSScreen? {
        NSScreen.screens.first { isUSBMonitorName($0.localizedName) }
    }

    static var isUSBMonitorConnected: Bool { usbMonitorScreen != nil }

    static var allScreenNames: [String] {
        NSScreen.screens.map(\.localizedName)
    }
}
