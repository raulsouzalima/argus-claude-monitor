import ClaudeMonitorKit
import SwiftUI

struct RTKSavingsCard: View {
    @EnvironmentObject var state: AppState

    private var stats: RTKStats { state.rtkStats }

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 16) {
                Label("RTK TOKEN SAVINGS", systemImage: "bolt.fill")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.cmGray)
                    .kerning(1.5)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(formatK(stats.savedTokens))
                        .font(.system(size: 42, weight: .bold, design: .monospaced))
                        .foregroundColor(.cmGreen)
                    Text("tokens saved")
                        .font(.system(size: 13))
                        .foregroundColor(.cmGray)
                }

                MeterBar(value: stats.savingsPercent / 100, color: meterColor(stats.savingsPercent), height: 10)

                HStack {
                    Text(String(format: "%.1f%%", stats.savingsPercent))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(meterColor(stats.savingsPercent))
                    Text("efficiency")
                        .font(.system(size: 11))
                        .foregroundColor(.cmGray)
                    Spacer()
                    stat(label: "cmds", value: "\(stats.totalCommands)")
                    stat(label: "total", value: formatK(stats.totalTokens))
                    stat(label: "time", value: stats.execTimeSummary)
                }

                Divider().background(Color.white.opacity(0.08))

                HStack {
                    Text("TODAY")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(.cmGray)
                        .kerning(1.5)
                    Spacer()
                    stat(label: "cmds", value: "\(stats.todayCommands)")
                    stat(label: "saved", value: formatK(stats.todaySavedTokens))
                }
            }
        }
    }

    private func meterColor(_ pct: Double) -> Color {
        switch pct {
        case 80...: return .cmGreen
        case 50..<80: return .cmOrange
        default: return .cmRed
        }
    }

    private func stat(label: String, value: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.cmGray)
        }
        .frame(minWidth: 44)
    }
}

private func formatK(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
    if n >= 1_000     { return String(format: "%.1fK", Double(n) / 1_000) }
    return "\(n)"
}
