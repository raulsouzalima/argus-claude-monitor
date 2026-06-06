import AppKit

public struct DisplayService {
    public static func isUSBMonitorName(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.contains("usbmonitor") || lower.contains("usb monitor") || lower.contains("usb35")
    }

    public static var usbMonitorScreen: NSScreen? {
        NSScreen.screens.first { isUSBMonitorName($0.localizedName) }
    }

    public static var isUSBMonitorConnected: Bool { usbMonitorScreen != nil }

    public static var allScreenNames: [String] {
        NSScreen.screens.map(\.localizedName)
    }
}
