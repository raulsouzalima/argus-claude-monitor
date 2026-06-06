import Foundation

struct RTKStats {
    var totalCommands: Int = 0
    var inputTokens: Int = 0
    var outputTokens: Int = 0
    var savedTokens: Int = 0
    var savingsPercent: Double = 0
    var totalExecTimeMs: Int64 = 0
    var todayCommands: Int = 0
    var todaySavedTokens: Int = 0

    var totalTokens: Int { inputTokens + savedTokens }

    var execTimeSummary: String {
        let s = totalExecTimeMs / 1000
        if s < 60 { return "\(s)s" }
        return "\(s / 60)m \(s % 60)s"
    }
}

struct RTKCommand: Identifiable {
    var id: Int
    var timestamp: Date
    var originalCmd: String
    var savedTokens: Int
    var savingsPercent: Double
    var execTimeMs: Int

    var shortCmd: String {
        let trimmed = originalCmd.trimmingCharacters(in: .whitespaces)
        if trimmed.count <= 50 { return trimmed }
        return String(trimmed.prefix(47)) + "..."
    }

    var savingsLabel: String {
        savingsPercent > 0 ? String(format: "+%.0f%%", savingsPercent) : "0%"
    }

    var savingsColor: SavingsLevel {
        switch savingsPercent {
        case 80...: return .high
        case 40..<80: return .medium
        case 1..<40: return .low
        default: return .none
        }
    }

    enum SavingsLevel { case high, medium, low, none }
}
