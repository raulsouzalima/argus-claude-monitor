import Foundation

public class ClaudeAIConfig: ObservableObject {
    private let defaults: UserDefaults

    @Published public var messageLimit: Int { didSet { defaults.set(messageLimit, forKey: "cm_messageLimit") } }
    @Published public var windowHours: Int { didSet { defaults.set(windowHours, forKey: "cm_windowHours") } }
    @Published public var messagesUsed: Int { didSet { defaults.set(messagesUsed, forKey: "cm_messagesUsed") } }
    @Published public var windowStartTime: Date { didSet { defaults.set(windowStartTime, forKey: "cm_windowStartTime") } }
    @Published public var anthropicAPIKey: String { didSet { defaults.set(anthropicAPIKey, forKey: "cm_anthropicAPIKey") } }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        messageLimit = defaults.integer(forKey: "cm_messageLimit") > 0 ? defaults.integer(forKey: "cm_messageLimit") : 100
        windowHours  = defaults.integer(forKey: "cm_windowHours")  > 0 ? defaults.integer(forKey: "cm_windowHours")  : 5
        messagesUsed = defaults.integer(forKey: "cm_messagesUsed")
        windowStartTime = (defaults.object(forKey: "cm_windowStartTime") as? Date) ?? Date()
        anthropicAPIKey = defaults.string(forKey: "cm_anthropicAPIKey") ?? ""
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
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    public func addMessage() {
        if isWindowExpired { resetWindow() }
        messagesUsed = min(messageLimit, messagesUsed + 1)
    }

    public func resetWindow() {
        messagesUsed = 0
        windowStartTime = Date()
    }
}
