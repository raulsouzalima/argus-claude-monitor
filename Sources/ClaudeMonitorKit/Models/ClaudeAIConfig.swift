import Foundation

class ClaudeAIConfig: ObservableObject {
    private let defaults: UserDefaults

    @Published var messageLimit: Int { didSet { defaults.set(messageLimit, forKey: "cm_messageLimit") } }
    @Published var windowHours: Int { didSet { defaults.set(windowHours, forKey: "cm_windowHours") } }
    @Published var messagesUsed: Int { didSet { defaults.set(messagesUsed, forKey: "cm_messagesUsed") } }
    @Published var windowStartTime: Date { didSet { defaults.set(windowStartTime, forKey: "cm_windowStartTime") } }
    @Published var anthropicAPIKey: String { didSet { defaults.set(anthropicAPIKey, forKey: "cm_anthropicAPIKey") } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        messageLimit = defaults.integer(forKey: "cm_messageLimit") > 0 ? defaults.integer(forKey: "cm_messageLimit") : 100
        windowHours  = defaults.integer(forKey: "cm_windowHours")  > 0 ? defaults.integer(forKey: "cm_windowHours")  : 5
        messagesUsed = defaults.integer(forKey: "cm_messagesUsed")
        windowStartTime = (defaults.object(forKey: "cm_windowStartTime") as? Date) ?? Date()
        anthropicAPIKey = defaults.string(forKey: "cm_anthropicAPIKey") ?? ""
    }

    var windowEndTime: Date { windowStartTime.addingTimeInterval(TimeInterval(windowHours * 3600)) }
    var timeUntilReset: TimeInterval { max(0, windowEndTime.timeIntervalSinceNow) }
    var isWindowExpired: Bool { windowEndTime < Date() }
    var usagePercent: Double { messageLimit > 0 ? min(1, Double(messagesUsed) / Double(messageLimit)) : 0 }

    var timeUntilResetLabel: String {
        let secs = Int(timeUntilReset)
        if secs <= 0 { return "Expired — tap Reset" }
        let h = secs / 3600
        let m = (secs % 3600) / 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    func addMessage() {
        if isWindowExpired { resetWindow() }
        messagesUsed = min(messageLimit, messagesUsed + 1)
    }

    func resetWindow() {
        messagesUsed = 0
        windowStartTime = Date()
    }
}
