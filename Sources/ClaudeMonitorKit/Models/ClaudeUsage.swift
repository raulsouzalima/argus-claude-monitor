import Foundation

// Mirrors the Claude.ai usage surfaced by the Claude app and Claude Code's /usage.
// Source: GET https://api.anthropic.com/api/oauth/usage
public struct ClaudeUsageWindow: Equatable {
    public let utilization: Double          // 0–100 percent
    public let resetsAt: Date?

    public init(utilization: Double, resetsAt: Date?) {
        self.utilization = utilization
        self.resetsAt = resetsAt
    }

    public var fraction: Double { min(1, max(0, utilization / 100)) }

    public var resetLabel: String {
        guard let resetsAt else { return "—" }
        // Round (not truncate) so a value exactly N hours away doesn't read as
        // N-1h after a sub-second sliver of wall-clock has elapsed.
        let secs = Int(resetsAt.timeIntervalSinceNow.rounded())
        if secs <= 0 { return "resetting…" }
        let d = secs / 86400
        let h = (secs % 86400) / 3600
        let m = (secs % 3600) / 60
        if d > 0 { return "\(d)d \(h)h" }
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

public struct ClaudeUsage: Equatable {
    public let session: ClaudeUsageWindow?      // five_hour
    public let weeklyAll: ClaudeUsageWindow?    // seven_day (all models)
    public let weeklyOpus: ClaudeUsageWindow?   // seven_day_opus
    public let fetchedAt: Date

    public init(session: ClaudeUsageWindow?,
                weeklyAll: ClaudeUsageWindow?,
                weeklyOpus: ClaudeUsageWindow?,
                fetchedAt: Date = Date()) {
        self.session = session
        self.weeklyAll = weeklyAll
        self.weeklyOpus = weeklyOpus
        self.fetchedAt = fetchedAt
    }

    // Parses the JSON body returned by /api/oauth/usage.
    public static func parse(_ data: Data) -> ClaudeUsage? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoNoFrac = ISO8601DateFormatter()
        isoNoFrac.formatOptions = [.withInternetDateTime]

        func window(_ key: String) -> ClaudeUsageWindow? {
            guard let w = obj[key] as? [String: Any] else { return nil }
            let util = (w["utilization"] as? Double) ?? 0
            var reset: Date?
            if let s = w["resets_at"] as? String {
                reset = iso.date(from: s) ?? isoNoFrac.date(from: s)
            }
            return ClaudeUsageWindow(utilization: util, resetsAt: reset)
        }

        return ClaudeUsage(
            session: window("five_hour"),
            weeklyAll: window("seven_day"),
            weeklyOpus: window("seven_day_opus")
        )
    }
}
