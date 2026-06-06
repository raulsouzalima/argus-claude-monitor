import Foundation
import Testing
@testable import ClaudeMonitorKit

@Suite struct DisplayServiceTests {

    @Test func usbMonitorNamePatterns_matched() {
        let matchingNames = ["UsbMonitor", "USB Monitor", "USB35INCHIPSV2", "usb monitor pro"]
        for name in matchingNames {
            #expect(DisplayService.isUSBMonitorName(name), "Expected '\(name)' to match")
        }
    }

    @Test func nonUSBMonitorNames_notMatched() {
        let nonMatchingNames = ["Color LCD", "Built-in Retina Display", "DELL U2722D", "LG UltraFine"]
        for name in nonMatchingNames {
            #expect(!DisplayService.isUSBMonitorName(name), "Expected '\(name)' NOT to match")
        }
    }

    @Test func caseInsensitiveMatching() {
        #expect(DisplayService.isUSBMonitorName("USBMONITOR"))
        #expect(DisplayService.isUSBMonitorName("usbmonitor"))
        #expect(DisplayService.isUSBMonitorName("UsbMonitor"))
    }

    @Test func allScreenNamesReturnsNonEmptyArray() {
        // Verifies the call doesn't crash — result varies by machine
        #expect(!DisplayService.allScreenNames.isEmpty)
    }
}
