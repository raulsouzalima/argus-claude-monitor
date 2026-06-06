import Foundation
import Testing
@testable import ClaudeMonitorKit

@Suite struct ClaudeUsageWindowTests {

    @Test func fractionClampsAndScales() {
        #expect(ClaudeUsageWindow(utilization: 0, resetsAt: nil).fraction == 0)
        #expect(abs(ClaudeUsageWindow(utilization: 50, resetsAt: nil).fraction - 0.5) < 0.001)
        #expect(ClaudeUsageWindow(utilization: 150, resetsAt: nil).fraction == 1)
        #expect(ClaudeUsageWindow(utilization: -10, resetsAt: nil).fraction == 0)
    }

    @Test func resetLabelNilWindow() {
        #expect(ClaudeUsageWindow(utilization: 0, resetsAt: nil).resetLabel == "—")
    }

    @Test func resetLabelPast() {
        let w = ClaudeUsageWindow(utilization: 0, resetsAt: Date(timeIntervalSinceNow: -60))
        #expect(w.resetLabel == "resetting…")
    }

    @Test func resetLabelMinutes() {
        let w = ClaudeUsageWindow(utilization: 0, resetsAt: Date(timeIntervalSinceNow: 22 * 60))
        #expect(w.resetLabel == "22m")
    }

    @Test func resetLabelHoursAndMinutes() {
        let w = ClaudeUsageWindow(utilization: 0, resetsAt: Date(timeIntervalSinceNow: 3 * 3600 + 15 * 60))
        #expect(w.resetLabel == "3h 15m")
    }

    @Test func resetLabelDaysAndHours() {
        let w = ClaudeUsageWindow(utilization: 0, resetsAt: Date(timeIntervalSinceNow: 2 * 86400 + 5 * 3600))
        #expect(w.resetLabel == "2d 5h")
    }
}

@Suite struct ClaudeUsageParseTests {

    // Mirrors the real /api/oauth/usage payload shape.
    private let sample = """
    {
        "five_hour": { "utilization": 82.0, "resets_at": "2026-06-06T21:50:00.458759+00:00" },
        "seven_day": { "utilization": 9.0, "resets_at": "2026-06-12T01:00:00.458781+00:00" },
        "seven_day_opus": null,
        "extra_usage": { "is_enabled": false }
    }
    """.data(using: .utf8)!

    @Test func parsesSessionWindow() {
        let u = ClaudeUsage.parse(sample)
        #expect(u != nil)
        #expect(u?.session?.utilization == 82.0)
        #expect(u?.session?.resetsAt != nil)
    }

    @Test func parsesWeeklyAll() {
        let u = ClaudeUsage.parse(sample)
        #expect(u?.weeklyAll?.utilization == 9.0)
    }

    @Test func nullWindowBecomesNil() {
        let u = ClaudeUsage.parse(sample)
        #expect(u?.weeklyOpus == nil)
    }

    @Test func parsesResetTimestampWithFractionalSeconds() {
        let u = ClaudeUsage.parse(sample)
        let expected = ISO8601DateFormatter().date(from: "2026-06-06T21:50:00+00:00")!
        let actual = u!.session!.resetsAt!
        #expect(abs(actual.timeIntervalSince(expected)) < 1.0)
    }

    @Test func handlesResetTimestampWithoutFractionalSeconds() {
        let data = """
        { "five_hour": { "utilization": 50.0, "resets_at": "2026-06-06T21:50:00+00:00" } }
        """.data(using: .utf8)!
        let u = ClaudeUsage.parse(data)
        #expect(u?.session?.resetsAt != nil)
    }

    @Test func returnsNilOnGarbage() {
        #expect(ClaudeUsage.parse(Data("not json".utf8)) == nil)
    }

    @Test func missingWindowsAreNil() {
        let data = "{}".data(using: .utf8)!
        let u = ClaudeUsage.parse(data)
        #expect(u != nil)
        #expect(u?.session == nil)
        #expect(u?.weeklyAll == nil)
    }
}
