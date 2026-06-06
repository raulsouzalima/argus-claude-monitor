import SwiftUI
import ClaudeMonitorKit

// Plain value snapshot — safe to use with ImageRenderer (no EnvironmentObject needed)
struct DashboardSnapshot {
    let rtkStats: RTKStats
    let recentCommands: [RTKCommand]
    let messagesUsed: Int
    let messageLimit: Int
    let timeUntilResetLabel: String
    let isWindowExpired: Bool
    let usagePercent: Double

    static func from(_ state: AppState) -> DashboardSnapshot {
        let cfg = state.claudeConfig
        return DashboardSnapshot(
            rtkStats:            state.rtkStats,
            recentCommands:      state.recentCommands,
            messagesUsed:        cfg.messagesUsed,
            messageLimit:        cfg.messageLimit,
            timeUntilResetLabel: cfg.timeUntilResetLabel,
            isWindowExpired:     cfg.isWindowExpired,
            usagePercent:        cfg.usagePercent
        )
    }
}

// Portrait 320×480 or landscape 480×320.
struct CompactDashboardView: View {
    let snapshot: DashboardSnapshot
    var isLandscape: Bool = false

    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if isLandscape {
                // Two-column: stats on left, activity on right
                VStack(spacing: 0) {
                    header
                    divider
                    HStack(alignment: .top, spacing: 0) {
                        VStack(spacing: 0) {
                            rtkBlock
                            divider
                            claudeBlock
                            Spacer(minLength: 0)
                        }
                        .frame(width: 230)
                        Rectangle().fill(Color.white.opacity(0.08)).frame(width: 1)
                        activityBlock
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(width: 480, height: 320)
            } else {
                VStack(spacing: 0) {
                    header
                    divider
                    rtkBlock
                    divider
                    claudeBlock
                    divider
                    activityBlock
                    Spacer(minLength: 0)
                }
                .frame(width: 320, height: 480)
            }
        }
        .background(Color.black)
        .onReceive(ticker) { now = $0 }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("CLAUDE MONITOR")
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundColor(.cmGray)
                .kerning(1)
            Spacer()
            Text(now, format: .dateTime.hour().minute())
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
    }

    // MARK: - RTK block

    private var rtkBlock: some View {
        let s = snapshot.rtkStats
        let pct = s.savingsPercent
        let color: Color = pct >= 80 ? .cmGreen : .cmOrange
        return VStack(alignment: .leading, spacing: 5) {
            sectionLabel("RTK SAVINGS", icon: "bolt.fill")
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(formatK(s.savedTokens))
                    .font(.system(size: 26, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
                Text("saved")
                    .font(.system(size: 10))
                    .foregroundColor(.cmGray)
                Spacer()
                Text(String(format: "%.0f%%", pct))
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .foregroundColor(color)
            }
            CompactMeter(value: pct / 100, color: color)
            HStack(spacing: 14) {
                miniStat(label: "cmds",  value: "\(s.totalCommands)")
                miniStat(label: "today", value: formatK(s.todaySavedTokens))
                miniStat(label: "time",  value: s.execTimeSummary)
                Spacer()
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    // MARK: - Claude.ai block

    private var claudeBlock: some View {
        let pct = snapshot.usagePercent
        let color: Color = pct >= 0.9 ? .cmRed : pct >= 0.65 ? .cmOrange : .cmBlue
        return VStack(alignment: .leading, spacing: 5) {
            sectionLabel("CLAUDE.AI", icon: "bubble.left.fill")
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(snapshot.messagesUsed)")
                    .font(.system(size: 26, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
                Text("/ \(snapshot.messageLimit) msgs")
                    .font(.system(size: 10))
                    .foregroundColor(.cmGray)
                Spacer()
                Text(String(format: "%.0f%%", pct * 100))
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .foregroundColor(color)
            }
            CompactMeter(value: pct, color: color)
            Text(snapshot.isWindowExpired ? "Window expired" : "Resets in \(snapshot.timeUntilResetLabel)")
                .font(.system(size: 10))
                .foregroundColor(snapshot.isWindowExpired ? .cmOrange : .cmGray)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    // MARK: - Activity block

    private var activityBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            sectionLabel("RECENT", icon: "clock.fill")
                .padding(.bottom, 2)
            ForEach(snapshot.recentCommands.prefix(8)) { cmd in
                HStack(spacing: 6) {
                    Text(timeStr(cmd.timestamp))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.cmGray)
                        .frame(width: 32, alignment: .leading)
                    Text(cmd.shortCmd)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(cmd.savingsLabel)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundColor(savingsColor(cmd.savingsColor))
                        .frame(width: 34, alignment: .trailing)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    // MARK: - Helpers

    private func sectionLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 9, weight: .semibold, design: .monospaced))
            .foregroundColor(.cmGray)
            .kerning(1)
    }

    private func miniStat(label: String, value: String) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 8))
                .foregroundColor(.cmGray)
        }
    }

    private func timeStr(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func savingsColor(_ level: RTKCommand.SavingsLevel) -> Color {
        switch level {
        case .high:   return .cmGreen
        case .medium: return .cmOrange
        case .low:    return Color(red: 0.8, green: 0.8, blue: 0.3)
        case .none:   return .cmGray
        }
    }
}

private struct CompactMeter: View {
    var value: Double
    var color: Color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08)).frame(height: 6)
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * min(1, max(0, value)), height: 6)
            }
        }
        .frame(height: 6)
    }
}

private func formatK(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
    if n >= 1_000     { return String(format: "%.1fK", Double(n) / 1_000) }
    return "\(n)"
}
