import ClaudeMonitorKit
import SwiftUI

struct RecentActivityCard: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("RECENT ACTIVITY", systemImage: "clock.fill")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(.cmGray)
                        .kerning(1.5)
                    Spacer()
                    Text("last \(state.recentCommands.count) commands")
                        .font(.system(size: 10))
                        .foregroundColor(.cmGray)
                }

                if state.recentCommands.isEmpty {
                    Text("No RTK commands recorded yet.")
                        .font(.system(size: 12))
                        .foregroundColor(.cmGray)
                        .padding(.top, 4)
                } else {
                    ForEach(state.recentCommands) { cmd in
                        ActivityRow(cmd: cmd)
                        if cmd.id != state.recentCommands.last?.id {
                            Divider().background(Color.white.opacity(0.05))
                        }
                    }
                }
            }
        }
    }
}

private struct ActivityRow: View {
    let cmd: RTKCommand

    private var savingsColor: Color {
        switch cmd.savingsColor {
        case .high:   return .cmGreen
        case .medium: return .cmOrange
        case .low:    return Color(red: 0.7, green: 0.7, blue: 0.3)
        case .none:   return .cmGray
        }
    }

    private var timeLabel: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: cmd.timestamp)
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(timeLabel)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.cmGray)
                .frame(width: 36, alignment: .leading)

            Text(cmd.shortCmd)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            if cmd.savedTokens > 0 {
                Text("+\(cmd.savedTokens)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(savingsColor)
                    .frame(width: 52, alignment: .trailing)
            }

            Text(cmd.savingsLabel)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(savingsColor)
                .frame(width: 40, alignment: .trailing)
        }
        .padding(.vertical, 2)
    }
}
