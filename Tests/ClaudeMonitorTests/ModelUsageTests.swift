import Foundation
import Testing
@testable import ClaudeMonitorKit

@Suite struct ModelUsageDisplayNameTests {

    @Test func opusVersioned() {
        #expect(ModelUsage(modelID: "claude-opus-4-7", tokens: 1).displayName == "Opus 4.7")
    }

    @Test func sonnetVersioned() {
        #expect(ModelUsage(modelID: "claude-sonnet-4-6", tokens: 1).displayName == "Sonnet 4.6")
    }

    @Test func haikuWithDatedSnapshotStripped() {
        #expect(ModelUsage(modelID: "claude-haiku-4-5-20251001", tokens: 1).displayName == "Haiku 4.5")
    }

    @Test func unknownFormatFallsBack() {
        #expect(ModelUsage(modelID: "gpt-weird", tokens: 1).displayName == "Gpt weird")
    }
}

@Suite struct ClaudeStatsParseTests {

    private let sample = """
    {
      "modelUsage": {
        "claude-sonnet-4-6": { "inputTokens": 843, "outputTokens": 139557 },
        "claude-opus-4-7": { "inputTokens": 666, "outputTokens": 125213 },
        "claude-haiku-4-5-20251001": { "inputTokens": 76, "outputTokens": 2067 },
        "claude-unused-1-0": { "inputTokens": 0, "outputTokens": 0 }
      }
    }
    """.data(using: .utf8)!

    @Test func sumsInputPlusOutput() {
        let models = ClaudeStats.parse(sample)
        let sonnet = models.first { $0.modelID == "claude-sonnet-4-6" }
        #expect(sonnet?.tokens == 140400)
    }

    @Test func sortedDescendingByTokens() {
        let models = ClaudeStats.parse(sample)
        #expect(models.map(\.modelID) == [
            "claude-sonnet-4-6",
            "claude-opus-4-7",
            "claude-haiku-4-5-20251001",
        ])
    }

    @Test func dropsZeroTokenModels() {
        let models = ClaudeStats.parse(sample)
        #expect(!models.contains { $0.modelID == "claude-unused-1-0" })
    }

    @Test func emptyOnGarbage() {
        #expect(ClaudeStats.parse(Data("nope".utf8)).isEmpty)
    }

    @Test func emptyWhenNoModelUsageKey() {
        #expect(ClaudeStats.parse(Data("{}".utf8)).isEmpty)
    }
}
