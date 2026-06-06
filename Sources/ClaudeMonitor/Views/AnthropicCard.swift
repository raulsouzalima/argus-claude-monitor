import ClaudeMonitorKit
import SwiftUI

struct AnthropicCard: View {
    @EnvironmentObject var state: AppState
    @State private var showAPIInput = false
    @State private var apiKeyInput  = ""

    private var config: ClaudeAIConfig { state.claudeConfig }
    private var rateLimit: AnthropicRateLimit? { state.anthropicRateLimit }

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label("ANTHROPIC API RATE LIMITS", systemImage: "chart.bar.fill")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(.cmGray)
                        .kerning(1.5)
                    Spacer()
                    if let rl = rateLimit {
                        Text("checked \(rl.fetchedAtLabel)")
                            .font(.system(size: 10))
                            .foregroundColor(.cmGray)
                    }
                }

                if config.anthropicAPIKey.isEmpty || showAPIInput {
                    apiKeyPanel
                } else if let rl = rateLimit {
                    rateLimitPanel(rl)
                } else {
                    emptyPanel
                }
            }
        }
    }

    private var emptyPanel: some View {
        HStack(spacing: 12) {
            Text("API key configured. Fetch live rate limits on demand.")
                .font(.system(size: 12))
                .foregroundColor(.cmGray)
            Spacer()
            checkButton
            Button("Change Key") { showAPIInput = true }
                .buttonStyle(MonitorButtonStyle(color: .cmGray))
        }
    }

    private var apiKeyPanel: some View {
        HStack(spacing: 8) {
            SecureField("sk-ant-...", text: $apiKeyInput)
                .textFieldStyle(.plain)
                .font(.system(size: 12, design: .monospaced))
                .padding(6)
                .background(Color.white.opacity(0.05))
                .cornerRadius(5)
            Button("Save") {
                config.anthropicAPIKey = apiKeyInput.trimmingCharacters(in: .whitespaces)
                apiKeyInput  = ""
                showAPIInput = false
            }
            .buttonStyle(MonitorButtonStyle(color: .cmGreen))
            .disabled(apiKeyInput.isEmpty)
        }
    }

    private func rateLimitPanel(_ rl: AnthropicRateLimit) -> some View {
        HStack(spacing: 24) {
            rateLimitGroup(
                label: "REQUESTS",
                used: rl.requestsUsed,
                limit: rl.requestsLimit,
                pct: rl.requestsPercent,
                reset: rl.requestsReset
            )
            Divider().background(Color.white.opacity(0.08))
            rateLimitGroup(
                label: "TOKENS",
                used: rl.tokensUsed,
                limit: rl.tokensLimit,
                pct: rl.tokensPercent,
                reset: rl.tokensReset
            )
            Spacer()
            VStack(spacing: 8) {
                checkButton
                Button("Change Key") { showAPIInput = true }
                    .buttonStyle(MonitorButtonStyle(color: .cmGray))
            }
        }
    }

    private func rateLimitGroup(label: String, used: Int, limit: Int, pct: Double, reset: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(.cmGray)
                .kerning(1.5)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(used)")
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundColor(pct > 0.8 ? .cmRed : .white)
                Text("/ \(formatK(limit))")
                    .font(.system(size: 12))
                    .foregroundColor(.cmGray)
            }
            MeterBar(value: pct, color: pct > 0.8 ? .cmRed : .cmBlue, height: 6)
                .frame(width: 140)
            if !reset.isEmpty {
                Text("resets \(reset)")
                    .font(.system(size: 10))
                    .foregroundColor(.cmGray)
                    .lineLimit(1)
            }
        }
    }

    private var checkButton: some View {
        Button(action: { state.checkAnthropicRateLimits() }) {
            HStack(spacing: 4) {
                if state.isCheckingAPI {
                    ProgressView().scaleEffect(0.6).frame(width: 12, height: 12)
                } else {
                    Image(systemName: "arrow.clockwise")
                }
                Text(state.isCheckingAPI ? "Checking…" : "Check Now")
            }
        }
        .buttonStyle(MonitorButtonStyle(color: .cmBlue))
        .disabled(state.isCheckingAPI || config.anthropicAPIKey.isEmpty)
    }
}

private func formatK(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
    if n >= 1_000     { return String(format: "%.1fK", Double(n) / 1_000) }
    return "\(n)"
}
