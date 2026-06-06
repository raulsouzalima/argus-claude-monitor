import Foundation

public struct RTKStats {
    public init() {}
    public var totalCommands: Int = 0
    public var inputTokens: Int = 0
    public var outputTokens: Int = 0
    public var savedTokens: Int = 0
    public var savingsPercent: Double = 0
    public var totalExecTimeMs: Int64 = 0
    public var todayCommands: Int = 0
    public var todaySavedTokens: Int = 0

    public var totalTokens: Int { inputTokens + savedTokens }

    public var execTimeSummary: String {
        let s = totalExecTimeMs / 1000
        if s < 60 { return "\(s)s" }
        return "\(s / 60)m \(s % 60)s"
    }
}

public struct RTKCommand: Identifiable {
    public var id: Int
    public var timestamp: Date
    public var originalCmd: String
    public var savedTokens: Int
    public var savingsPercent: Double
    public var execTimeMs: Int

    public var shortCmd: String {
        let trimmed = originalCmd.trimmingCharacters(in: .whitespaces)
        if trimmed.count <= 50 { return trimmed }
        return String(trimmed.prefix(47)) + "..."
    }

    public var savingsLabel: String {
        savingsPercent > 0 ? String(format: "+%.0f%%", savingsPercent) : "0%"
    }

    public var savingsColor: SavingsLevel {
        switch savingsPercent {
        case 80...: return .high
        case 40..<80: return .medium
        case 1..<40: return .low
        default: return .none
        }
    }

    public enum SavingsLevel { case high, medium, low, none }
}
