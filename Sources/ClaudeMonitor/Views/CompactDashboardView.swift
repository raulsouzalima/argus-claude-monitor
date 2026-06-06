import SwiftUI
import ClaudeMonitorKit

// Plain value snapshot — safe to use with ImageRenderer (no EnvironmentObject needed)
struct DashboardSnapshot {
    let rtkStats: RTKStats
    let usage: ClaudeUsage?

    static func from(_ state: AppState) -> DashboardSnapshot {
        DashboardSnapshot(rtkStats: state.rtkStats, usage: state.claudeUsage)
    }
}

// Landscape 480×320 layout for the USB35INCHIPSV2 display.
struct CompactDashboardView: View {
    let snapshot: DashboardSnapshot
    var isLandscape: Bool = true

    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            header
            divider
            HStack(alignment: .top, spacing: 0) {
                usageColumn
                    .frame(maxWidth: .infinity)
                Rectangle().fill(Color.white.opacity(0.08)).frame(width: 1)
                rtkColumn
                    .frame(width: 180)
            }
            Spacer(minLength: 0)
        }
        .frame(width: isLandscape ? 480 : 320, height: isLandscape ? 320 : 480)
        .background(Color.black)
        .onReceive(ticker) { now = $0 }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Text("CLAUDE MONITOR")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(.cmGray)
                .kerning(1.5)
            Spacer()
            Text(now, format: .dateTime.hour().minute())
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
    }

    // MARK: Usage column (Claude.ai limits)

    private var usageColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("CLAUDE USAGE", icon: "gauge.with.needle")

            if let u = snapshot.usage {
                usageRow("Session", window: u.session, blue: true)
                usageRow("Weekly · all models", window: u.weeklyAll, blue: false)
                usageRow("Weekly · Opus", window: u.weeklyOpus, blue: false)
            } else {
                Text("Sign in to Claude Code to load usage")
                    .font(.system(size: 11))
                    .foregroundColor(.cmGray)
                    .padding(.top, 6)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
    }

    private func usageRow(_ title: String, window: ClaudeUsageWindow?, blue: Bool) -> some View {
        let pct = window?.utilization ?? 0
        let frac = window?.fraction ?? 0
        let color: Color = pct >= 90 ? .cmRed : pct >= 70 ? .cmOrange : (blue ? .cmBlue : .cmGreen)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.9))
                Spacer()
                Text(window == nil ? "—" : String(format: "%.0f%%", pct))
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(window == nil ? .cmGray : color)
            }
            CompactMeter(value: frac, color: color)
            HStack {
                Spacer()
                Text(window.map { "resets in \($0.resetLabel)" } ?? "not available")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(.cmGray)
            }
        }
    }

    // MARK: RTK column

    private var rtkColumn: some View {
        let s = snapshot.rtkStats
        let pct = s.savingsPercent
        let color: Color = pct >= 80 ? .cmGreen : .cmOrange
        return VStack(alignment: .leading, spacing: 8) {
            sectionLabel("RTK SAVINGS", icon: "bolt.fill")
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(formatK(s.savedTokens))
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
                Text("saved")
                    .font(.system(size: 10))
                    .foregroundColor(.cmGray)
            }
            CompactMeter(value: pct / 100, color: color)
            HStack(spacing: 12) {
                miniStat("cmds", "\(s.totalCommands)")
                miniStat("eff", String(format: "%.0f%%", pct))
            }
            miniStat("today", formatK(s.todaySavedTokens))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
    }

    // MARK: Helpers

    private func sectionLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 10, weight: .semibold, design: .monospaced))
            .foregroundColor(.cmGray)
            .kerning(1)
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 8))
                .foregroundColor(.cmGray)
        }
    }
}

private struct CompactMeter: View {
    var value: Double
    var color: Color
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08)).frame(height: 7)
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * min(1, max(0, value)), height: 7)
            }
        }
        .frame(height: 7)
    }
}

private func formatK(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
    if n >= 1_000     { return String(format: "%.1fK", Double(n) / 1_000) }
    return "\(n)"
}
