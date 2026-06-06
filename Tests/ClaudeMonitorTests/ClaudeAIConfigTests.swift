import Foundation
import Testing
@testable import ClaudeMonitorKit

@Suite struct ClaudeAIConfigTests {

    private func makeConfig() -> ClaudeAIConfig {
        let suite = UserDefaults(suiteName: "ClaudeMonitorTests-\(UUID().uuidString)")!
        let config = ClaudeAIConfig(defaults: suite)
        config.messageLimit    = 100
        config.windowHours     = 5
        config.messagesUsed    = 0
        config.windowStartTime = Date()
        return config
    }

    // MARK: usagePercent

    @Test func usagePercentZero() {
        let config = makeConfig()
        config.messagesUsed = 0
        #expect(config.usagePercent == 0)
    }

    @Test func usagePercentHalf() {
        let config = makeConfig()
        config.messagesUsed = 50
        #expect(abs(config.usagePercent - 0.5) < 0.001)
    }

    @Test func usagePercentClampedAtOne() {
        let config = makeConfig()
        config.messagesUsed = 150
        #expect(abs(config.usagePercent - 1.0) < 0.001)
    }

    @Test func usagePercentZeroLimitReturnsZero() {
        let config = makeConfig()
        config.messageLimit = 0
        #expect(config.usagePercent == 0)
    }

    // MARK: Window expiry

    @Test func isWindowExpiredFalseWhenFresh() {
        let config = makeConfig()
        config.windowStartTime = Date()
        config.windowHours = 5
        #expect(!config.isWindowExpired)
    }

    @Test func isWindowExpiredTrueWhenPast() {
        let config = makeConfig()
        config.windowStartTime = Date(timeIntervalSinceNow: -(6 * 3600))
        config.windowHours = 5
        #expect(config.isWindowExpired)
    }

    @Test func timeUntilResetNeverNegative() {
        let config = makeConfig()
        config.windowStartTime = Date(timeIntervalSinceNow: -(10 * 3600))
        config.windowHours = 5
        #expect(config.timeUntilReset >= 0)
    }

    // MARK: timeUntilResetLabel

    @Test func timeUntilResetLabelExpired() {
        let config = makeConfig()
        config.windowStartTime = Date(timeIntervalSinceNow: -(10 * 3600))
        config.windowHours = 5
        #expect(config.timeUntilResetLabel == "Expired — tap Reset")
    }

    @Test func timeUntilResetLabelContainsHours() {
        let config = makeConfig()
        config.windowStartTime = Date(timeIntervalSinceNow: -(2 * 3600 + 30 * 60))
        config.windowHours = 5
        #expect(config.timeUntilResetLabel.contains("h"))
    }

    @Test func timeUntilResetLabelMinutesOnly() {
        let config = makeConfig()
        config.windowStartTime = Date(timeIntervalSinceNow: -(4 * 3600 + 45 * 60))
        config.windowHours = 5
        let label = config.timeUntilResetLabel
        #expect(!label.contains("h"))
        #expect(label.contains("m"))
    }

    // MARK: addMessage

    @Test func addMessageIncrementsCount() {
        let config = makeConfig()
        config.messagesUsed = 10
        config.addMessage()
        #expect(config.messagesUsed == 11)
    }

    @Test func addMessageDoesNotExceedLimit() {
        let config = makeConfig()
        config.messagesUsed = 100
        config.addMessage()
        #expect(config.messagesUsed == 100)
    }

    @Test func addMessageResetsExpiredWindow() {
        let config = makeConfig()
        config.windowStartTime = Date(timeIntervalSinceNow: -(10 * 3600))
        config.windowHours = 5
        config.messagesUsed = 50
        config.addMessage()
        #expect(config.messagesUsed == 1)
        #expect(!config.isWindowExpired)
    }

    // MARK: resetWindow

    @Test func resetWindowClearsCountAndUpdatesStart() {
        let config = makeConfig()
        config.messagesUsed = 75
        let before = Date()
        config.resetWindow()
        #expect(config.messagesUsed == 0)
        #expect(config.windowStartTime >= before)
        #expect(!config.isWindowExpired)
    }
}
