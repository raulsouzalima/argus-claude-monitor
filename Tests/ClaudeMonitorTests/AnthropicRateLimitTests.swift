import Foundation
import Testing
@testable import ClaudeMonitorKit

@Suite struct AnthropicRateLimitTests {

    private func makeLimit(reqLimit: Int, reqRemaining: Int,
                            tokLimit: Int, tokRemaining: Int) -> AnthropicRateLimit {
        AnthropicRateLimit(
            requestsLimit: reqLimit, requestsRemaining: reqRemaining, requestsReset: "",
            tokensLimit:   tokLimit, tokensRemaining:   tokRemaining, tokensReset:   ""
        )
    }

    @Test func requestsUsed() {
        let rl = makeLimit(reqLimit: 1000, reqRemaining: 750, tokLimit: 0, tokRemaining: 0)
        #expect(rl.requestsUsed == 250)
    }

    @Test func tokensUsed() {
        let rl = makeLimit(reqLimit: 0, reqRemaining: 0, tokLimit: 100_000, tokRemaining: 60_000)
        #expect(rl.tokensUsed == 40_000)
    }

    @Test func requestsPercentHalfUsed() {
        let rl = makeLimit(reqLimit: 200, reqRemaining: 100, tokLimit: 0, tokRemaining: 0)
        #expect(abs(rl.requestsPercent - 0.5) < 0.001)
    }

    @Test func tokensPercentFullyUsed() {
        let rl = makeLimit(reqLimit: 0, reqRemaining: 0, tokLimit: 50_000, tokRemaining: 0)
        #expect(abs(rl.tokensPercent - 1.0) < 0.001)
    }

    @Test func tokensPercentZeroLimitReturnsZero() {
        let rl = makeLimit(reqLimit: 0, reqRemaining: 0, tokLimit: 0, tokRemaining: 0)
        #expect(rl.tokensPercent == 0)
    }

    @Test func requestsPercentNoneUsed() {
        let rl = makeLimit(reqLimit: 500, reqRemaining: 500, tokLimit: 0, tokRemaining: 0)
        #expect(abs(rl.requestsPercent - 0.0) < 0.001)
    }

    @Test func fetchedAtLabelIsNotEmpty() {
        let rl = makeLimit(reqLimit: 100, reqRemaining: 50, tokLimit: 1000, tokRemaining: 500)
        #expect(!rl.fetchedAtLabel.isEmpty)
    }
}
