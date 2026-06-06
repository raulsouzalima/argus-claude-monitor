import ClaudeMonitorKit
import SwiftUI

struct ClaudeAICard: View {
    @EnvironmentObject var state: AppState

    @State private var showSettings = false
    @State private var limitInput   = ""
    @State private var hoursInput   = ""
    @State private var clockTick    = Date()
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    private var config: ClaudeAIConfig { state.claudeConfig }

    private var meterColor: Color {
        switch config.usagePercent {
        case 0.9...: return .cmRed
        case 0.65..<0.9: return .cmOrange
        default: return .cmBlue
        }
    }

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label("CLAUDE.AI USAGE", systemImage: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(.cmGray)
                        .kerning(1.5)
                    Spacer()
                    Button(action: { showSettings.toggle() }) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 12))
                            .foregroundColor(.cmGray)
                    }
                    .buttonStyle(.plain)
                }

                if showSettings {
                    settingsPanel
                } else {
                    usagePanel
                }
            }
        }
        .onReceive(timer) { clockTick = $0 }
    }

    private var usagePanel: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(config.messagesUsed)")
                    .font(.system(size: 42, weight: .bold, design: .monospaced))
                    .foregroundColor(meterColor)
                Text("/ \(config.messageLimit) messages")
                    .font(.system(size: 13))
                    .foregroundColor(.cmGray)
            }

            MeterBar(value: config.usagePercent, color: meterColor, height: 10)

            HStack {
                Text(String(format: "%.0f%%", config.usagePercent * 100))
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(meterColor)
                Text("used")
                    .font(.system(size: 11))
                    .foregroundColor(.cmGray)
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(config.isWindowExpired ? "Window expired" : "Resets in \(config.timeUntilResetLabel)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(config.isWindowExpired ? .cmOrange : .cmGray)
                }
            }

            HStack(spacing: 8) {
                Button("+1 Message") {
                    let next = config.messagesUsed + 1
                    try? "\(next)".write(toFile: ClaudeAIConfig.usageCountFile,
                                        atomically: true, encoding: .utf8)
                    config.reloadFromFile()
                }
                .buttonStyle(MonitorButtonStyle(color: .cmBlue))
                Button("Reset Window") { config.resetWindow() }
                    .buttonStyle(MonitorButtonStyle(color: .cmGray))
            }
            Text("Auto-tracked via Claude Code Stop hook")
                .font(.system(size: 9))
                .foregroundColor(.cmGray.opacity(0.6))
        }
    }

    private var settingsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Configure limits")
                .font(.system(size: 11))
                .foregroundColor(.cmGray)
            HStack {
                Text("Message limit")
                    .font(.system(size: 11))
                    .foregroundColor(.cmGray)
                    .frame(width: 100, alignment: .leading)
                TextField("\(config.messageLimit)", text: $limitInput)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, design: .monospaced))
                    .padding(4)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(4)
                    .frame(width: 60)
            }
            HStack {
                Text("Window hours")
                    .font(.system(size: 11))
                    .foregroundColor(.cmGray)
                    .frame(width: 100, alignment: .leading)
                TextField("\(config.windowHours)", text: $hoursInput)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, design: .monospaced))
                    .padding(4)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(4)
                    .frame(width: 60)
            }
            Button("Save") {
                if let l = Int(limitInput), l > 0 { config.messageLimit = l }
                if let h = Int(hoursInput), h > 0 { config.windowHours = h }
                showSettings = false
            }
            .buttonStyle(MonitorButtonStyle(color: .cmBlue))
        }
    }
}

struct MonitorButtonStyle: ButtonStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(configuration.isPressed ? 0.2 : 0.1))
            .cornerRadius(5)
    }
}
