import Foundation

// Fetches live Claude.ai usage (session + weekly limits) from the same endpoint
// Claude Code's /usage uses, authenticating with the OAuth token Claude Code
// stores in the macOS Keychain.
public struct ClaudeUsageService {
    static let endpoint = "https://api.anthropic.com/api/oauth/usage"
    static let keychainService = "Claude Code-credentials"

    // Reads the access token from the Keychain via the `security` CLI.
    // Claude Code refreshes this token in place, so reading fresh each poll
    // picks up rotations automatically.
    public static func accessToken() -> String? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        task.arguments = ["find-generic-password", "-s", keychainService, "-w"]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        do {
            try task.run()
            task.waitUntilExit()
        } catch { return nil }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard task.terminationStatus == 0,
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = obj["claudeAiOauth"] as? [String: Any],
              let token = oauth["accessToken"] as? String else {
            return nil
        }
        return token
    }

    public static func fetch() async -> ClaudeUsage? {
        guard let token = accessToken(),
              let url = URL(string: endpoint) else { return nil }

        var req = URLRequest(url: url, timeoutInterval: 10)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")

        guard let (data, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            NSLog("ClaudeUsageService: fetch failed (token=%@)", token.isEmpty ? "empty" : "present")
            return nil
        }
        return ClaudeUsage.parse(data)
    }
}
