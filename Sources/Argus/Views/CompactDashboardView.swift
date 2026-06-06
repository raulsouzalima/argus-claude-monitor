import SwiftUI
import ClaudeMonitorKit

// Plain value snapshot — safe to use with ImageRenderer (no EnvironmentObject needed)
struct DashboardSnapshot {
    let rtkStats: RTKStats
    let usage: ClaudeUsage?
    let modelUsage: [ModelUsage]

    static func from(_ state: AppState) -> DashboardSnapshot {
        DashboardSnapshot(rtkStats: state.rtkStats,
                          usage: state.claudeUsage,
                          modelUsage: state.modelUsage)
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
                rightColumn
                    .frame(width: 222)
            }
            Spacer(minLength: 0)
        }
        .frame(width: isLandscape ? 480 : 320,
               height: isLandscape ? 320 : 480,
               alignment: .top)
        .background(Color.black)
        .onReceive(ticker) { now = $0 }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                ClaudeMark(size: 20)
                Text("ARGUS")
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .kerning(2)
            }
            Spacer()
            Text(now, format: .dateTime.hour().minute())
                .font(.system(size: 16, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
    }

    // MARK: Usage column (Claude.ai limits)

    private var usageColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionLabel("CLAUDE USAGE", icon: "gauge.with.needle")

            if let u = snapshot.usage {
                usageRow("Session", window: u.session, blue: true)
                usageRow("Weekly · all models", window: u.weeklyAll, blue: false)
                usageRow("Weekly · Opus", window: u.weeklyOpus, blue: false)
            } else {
                Text("Sign in to Claude Code to load usage")
                    .font(.system(size: 14))
                    .foregroundColor(.cmGray)
                    .padding(.top, 6)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    private func usageRow(_ title: String, window: ClaudeUsageWindow?, blue: Bool) -> some View {
        let pct = window?.utilization ?? 0
        let frac = window?.fraction ?? 0
        let color: Color = pct >= 90 ? .cmRed : pct >= 70 ? .cmOrange : (blue ? .cmBlue : .cmGreen)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white.opacity(0.95))
                Spacer()
                Text(window == nil ? "—" : String(format: "%.0f%%", pct))
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundColor(window == nil ? .cmGray : color)
            }
            CompactMeter(value: frac, color: color, height: 12)
            HStack {
                Spacer()
                Text(window.map { "resets in \($0.resetLabel)" } ?? "not available")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.cmGray)
            }
        }
    }

    // MARK: Right column — usage by model + compact RTK

    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            modelSection
            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
            rtkLine
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    private var modelSection: some View {
        let models = snapshot.modelUsage
        let maxTokens = models.map(\.tokens).max() ?? 1
        let palette: [Color] = [.cmBlue, .cmGreen, .cmOrange, .cmGray]
        return VStack(alignment: .leading, spacing: 14) {
            sectionLabel("BY MODEL", icon: "cpu")
            if models.isEmpty {
                Text("No model stats yet")
                    .font(.system(size: 14))
                    .foregroundColor(.cmGray)
            } else {
                ForEach(Array(models.prefix(4).enumerated()), id: \.element.id) { idx, m in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(m.displayName)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white.opacity(0.95))
                            Spacer()
                            Text(formatK(m.tokens))
                                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                .foregroundColor(.cmGray)
                        }
                        CompactMeter(value: Double(m.tokens) / Double(maxTokens),
                                     color: palette[idx % palette.count], height: 11)
                    }
                }
            }
        }
    }

    private var rtkLine: some View {
        let s = snapshot.rtkStats
        let color: Color = s.savingsPercent >= 80 ? .cmGreen : .cmOrange
        return HStack(spacing: 7) {
            Image(systemName: "bolt.fill")
                .font(.system(size: 13))
                .foregroundColor(color)
            Text("RTK")
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(.cmGray)
            Text(formatK(s.savedTokens))
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            Text("saved")
                .font(.system(size: 13))
                .foregroundColor(.cmGray)
            Spacer()
            Text(String(format: "%.0f%%", s.savingsPercent))
                .font(.system(size: 16, weight: .semibold, design: .monospaced))
                .foregroundColor(color)
        }
    }

    // MARK: Helpers

    private func sectionLabel(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 14, weight: .semibold, design: .monospaced))
            .foregroundColor(.cmGray)
            .kerning(1)
    }

}

private struct CompactMeter: View {
    var value: Double
    var color: Color
    var height: CGFloat = 8
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08)).frame(height: height)
                Capsule()
                    .fill(color)
                    .frame(width: geo.size.width * min(1, max(0, value)), height: height)
            }
        }
        .frame(height: height)
    }
}

private func formatK(_ n: Int) -> String {
    if n >= 1_000_000 { return String(format: "%.1fM", Double(n) / 1_000_000) }
    if n >= 1_000     { return String(format: "%.1fK", Double(n) / 1_000) }
    return "\(n)"
}
