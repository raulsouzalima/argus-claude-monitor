import Foundation

public struct ClaudeStatsService {
    public static var defaultPath: String {
        NSHomeDirectory() + "/.claude/stats-cache.json"
    }

    public static func fetchModelUsage(path: String = defaultPath) -> [ModelUsage] {
        guard let data = FileManager.default.contents(atPath: path) else { return [] }
        return ClaudeStats.parse(data)
    }
}
