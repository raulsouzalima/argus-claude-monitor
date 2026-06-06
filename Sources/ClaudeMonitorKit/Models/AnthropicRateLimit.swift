import Foundation

public struct AnthropicRateLimit {
    public var requestsLimit: Int
    public var requestsRemaining: Int
    public var requestsReset: String
    public var tokensLimit: Int
    public var tokensRemaining: Int
    public var tokensReset: String
    public var fetchedAt: Date = Date()

    public var requestsUsed: Int { requestsLimit - requestsRemaining }
    public var tokensUsed: Int { tokensLimit - tokensRemaining }
    public var requestsPercent: Double { requestsLimit > 0 ? Double(requestsUsed) / Double(requestsLimit) : 0 }
    public var tokensPercent: Double { tokensLimit > 0 ? Double(tokensUsed) / Double(tokensLimit) : 0 }

    public var fetchedAtLabel: String {
        let f = DateFormatter()
        f.timeStyle = .short
        return f.string(from: fetchedAt)
    }
}
