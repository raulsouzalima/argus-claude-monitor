import Foundation

struct AnthropicRateLimit {
    var requestsLimit: Int
    var requestsRemaining: Int
    var requestsReset: String
    var tokensLimit: Int
    var tokensRemaining: Int
    var tokensReset: String
    var fetchedAt: Date = Date()

    var requestsUsed: Int { requestsLimit - requestsRemaining }
    var tokensUsed: Int { tokensLimit - tokensRemaining }
    var requestsPercent: Double { requestsLimit > 0 ? Double(requestsUsed) / Double(requestsLimit) : 0 }
    var tokensPercent: Double { tokensLimit > 0 ? Double(tokensUsed) / Double(tokensLimit) : 0 }

    var fetchedAtLabel: String {
        let f = DateFormatter()
        f.timeStyle = .short
        return f.string(from: fetchedAt)
    }
}
