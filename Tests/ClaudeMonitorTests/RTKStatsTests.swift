import Foundation
import Testing
@testable import ClaudeMonitorKit

@Suite struct RTKStatsTests {

    @Test func totalTokensSumsSavedAndInput() {
        var stats = RTKStats()
        stats.inputTokens = 50_000
        stats.savedTokens = 250_000
        #expect(stats.totalTokens == 300_000)
    }

    @Test func execTimeSummarySeconds() {
        var stats = RTKStats()
        stats.totalExecTimeMs = 45_000
        #expect(stats.execTimeSummary == "45s")
    }

    @Test func execTimeSummaryMinutesAndSeconds() {
        var stats = RTKStats()
        stats.totalExecTimeMs = 135_000
        #expect(stats.execTimeSummary == "2m 15s")
    }

    @Test func execTimeSummaryExactMinute() {
        var stats = RTKStats()
        stats.totalExecTimeMs = 60_000
        #expect(stats.execTimeSummary == "1m 0s")
    }

    @Test func defaultStatsAreZero() {
        let stats = RTKStats()
        #expect(stats.totalCommands == 0)
        #expect(stats.totalTokens == 0)
        #expect(stats.savingsPercent == 0)
    }
}

@Suite struct RTKCommandTests {

    private func makeCommand(cmd: String, saved: Int, pct: Double) -> RTKCommand {
        RTKCommand(id: 1, timestamp: Date(), originalCmd: cmd,
                   savedTokens: saved, savingsPercent: pct, execTimeMs: 0)
    }

    @Test func shortCmdTruncatesAt50Chars() {
        let long = String(repeating: "a", count: 60)
        let cmd = makeCommand(cmd: long, saved: 0, pct: 0)
        #expect(cmd.shortCmd.count == 50)
        #expect(cmd.shortCmd.hasSuffix("..."))
    }

    @Test func shortCmdPreservesShortCommand() {
        let cmd = makeCommand(cmd: "git status", saved: 0, pct: 0)
        #expect(cmd.shortCmd == "git status")
    }

    @Test func savingsLabelShowsPercent() {
        let cmd = makeCommand(cmd: "x", saved: 100, pct: 85.3)
        #expect(cmd.savingsLabel == "+85%")
    }

    @Test func savingsLabelZero() {
        let cmd = makeCommand(cmd: "x", saved: 0, pct: 0)
        #expect(cmd.savingsLabel == "0%")
    }

    @Test func savingsColorHigh() {
        let cmd = makeCommand(cmd: "x", saved: 100, pct: 95)
        #expect(cmd.savingsColor == .high)
    }

    @Test func savingsColorMedium() {
        let cmd = makeCommand(cmd: "x", saved: 50, pct: 60)
        #expect(cmd.savingsColor == .medium)
    }

    @Test func savingsColorLow() {
        let cmd = makeCommand(cmd: "x", saved: 10, pct: 20)
        #expect(cmd.savingsColor == .low)
    }

    @Test func savingsColorNone() {
        let cmd = makeCommand(cmd: "x", saved: 0, pct: 0)
        #expect(cmd.savingsColor == .none)
    }
}
