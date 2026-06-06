import Foundation

public class ClaudeAIConfig: ObservableObject {
    private let defaults: UserDefaults

    // Persisted in UserDefaults
    @Published public var messageLimit: Int { didSet { defaults.set(messageLimit, forKey: "cm_messageLimit") } }
    @Published public var windowHours: Int  { didSet { defaults.set(windowHours,  forKey: "cm_windowHours") } }
    @Published public var windowStartTime: Date { didSet { defaults.set(windowStartTime, forKey: "cm_windowStartTime") } }
    @Published public var anthropicAPIKey: String { didSet { defaults.set(anthropicAPIKey, forKey: "cm_anthropicAPIKey") } }

    // Sourced from ~/.claude/claude_usage_count (written by the Stop hook)
    @Published public var messagesUsed: Int = 0

    public static let usageCountFile = NSHomeDirectory() + "/.claude/claude_usage_count"
    public static let usageResetFile = NSHomeDirectory() + "/.claude/claude_usage_reset"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        messageLimit    = defaults.integer(forKey: "cm_messageLimit") > 0 ? defaults.integer(forKey: "cm_messageLimit") : 100
        windowHours     = defaults.integer(forKey: "cm_windowHours")  > 0 ? defaults.integer(forKey: "cm_windowHours")  : 5
        windowStartTime = (defaults.object(forKey: "cm_windowStartTime") as? Date) ?? Date()
        anthropicAPIKey = defaults.string(forKey: "cm_anthropicAPIKey") ?? ""
        messagesUsed    = Self.readCountFile()
    }

    public var windowEndTime: Date { windowStartTime.addingTimeInterval(TimeInterval(windowHours * 3600)) }
    public var timeUntilReset: TimeInterval { max(0, windowEndTime.timeIntervalSinceNow) }
    public var isWindowExpired: Bool { windowEndTime < Date() }
    public var usagePercent: Double { messageLimit > 0 ? min(1, Double(messagesUsed) / Double(messageLimit)) : 0 }

    public var timeUntilResetLabel: String {
        let secs = Int(timeUntilReset)
        if secs <= 0 { return "Expired — tap Reset" }
        let h = secs / 3600
        let m = (secs % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }

    // Called by AppState when the usage file changes
    public func reloadFromFile() {
        let count = Self.readCountFile()
        if count != messagesUsed { messagesUsed = count }
    }

    public func resetWindow() {
        messagesUsed = 0
        windowStartTime = Date()
        // Reset the hook-managed files too
        try? "0".write(toFile: Self.usageCountFile, atomically: true, encoding: .utf8)
        try? "\(Int(Date().timeIntervalSince1970))".write(
            toFile: Self.usageResetFile, atomically: true, encoding: .utf8)
    }

    private static func readCountFile() -> Int {
        guard let raw = try? String(contentsOfFile: usageCountFile, encoding: .utf8) else { return 0 }
        return Int(raw.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }
}
