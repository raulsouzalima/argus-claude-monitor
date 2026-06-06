import Foundation

// Per-model token consumption, read from Claude Code's local stats cache.
public struct ModelUsage: Equatable, Identifiable {
    public let modelID: String
    public let tokens: Int   // input + output (excludes cache), matching Claude Code's per-model stat

    public var id: String { modelID }

    public init(modelID: String, tokens: Int) {
        self.modelID = modelID
        self.tokens = tokens
    }

    // "claude-opus-4-7" -> "Opus 4.7", "claude-haiku-4-5-20251001" -> "Haiku 4.5"
    public var displayName: String {
        var s = modelID
        if s.hasPrefix("claude-") { s.removeFirst("claude-".count) }
        // drop a trailing dated snapshot like -20251001
        let parts = s.split(separator: "-")
        var kept: [Substring] = []
        for p in parts {
            if p.count == 8, Int(p) != nil { break }  // YYYYMMDD snapshot
            kept.append(p)
        }
        guard let family = kept.first else { return modelID }
        let version = kept.dropFirst().joined(separator: ".")
        let name = family.prefix(1).uppercased() + family.dropFirst()
        return version.isEmpty ? name : "\(name) \(version)"
    }
}

// Parses ~/.claude/stats-cache.json and returns per-model token totals, sorted desc.
public struct ClaudeStats {
    public static func parse(_ data: Data) -> [ModelUsage] {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let usage = obj["modelUsage"] as? [String: Any] else {
            return []
        }
        var result: [ModelUsage] = []
        for (model, raw) in usage {
            guard let m = raw as? [String: Any] else { continue }
            let input  = (m["inputTokens"]  as? Int) ?? 0
            let output = (m["outputTokens"] as? Int) ?? 0
            let total = input + output
            if total > 0 { result.append(ModelUsage(modelID: model, tokens: total)) }
        }
        return result.sorted { $0.tokens > $1.tokens }
    }
}
