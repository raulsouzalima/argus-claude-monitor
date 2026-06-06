import Foundation

public struct AnthropicService {
    // Makes a minimal API call to read current rate-limit headers.
    // Uses the models list endpoint — read-only, zero token cost.
    public static func fetchRateLimits(apiKey: String) async -> AnthropicRateLimit? {
        guard !apiKey.isEmpty,
              let url = URL(string: "https://api.anthropic.com/v1/models") else { return nil }

        var req = URLRequest(url: url, timeoutInterval: 10)
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        guard let (_, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse else { return nil }

        func intHeader(_ key: String) -> Int {
            for (k, v) in http.allHeaderFields {
                if let s = k as? String, s.lowercased() == key.lowercased(),
                   let str = v as? String, let n = Int(str) { return n }
            }
            return 0
        }
        func strHeader(_ key: String) -> String {
            for (k, v) in http.allHeaderFields {
                if let s = k as? String, s.lowercased() == key.lowercased(),
                   let str = v as? String { return str }
            }
            return ""
        }

        return AnthropicRateLimit(
            requestsLimit:      intHeader("anthropic-ratelimit-requests-limit"),
            requestsRemaining:  intHeader("anthropic-ratelimit-requests-remaining"),
            requestsReset:      strHeader("anthropic-ratelimit-requests-reset"),
            tokensLimit:        intHeader("anthropic-ratelimit-tokens-limit"),
            tokensRemaining:    intHeader("anthropic-ratelimit-tokens-remaining"),
            tokensReset:        strHeader("anthropic-ratelimit-tokens-reset")
        )
    }
}
