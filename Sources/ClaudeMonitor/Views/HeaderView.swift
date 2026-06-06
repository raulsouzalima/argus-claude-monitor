import ClaudeMonitorKit
import SwiftUI

struct HeaderView: View {
    @EnvironmentObject var state: AppState

    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("CLAUDE MONITOR")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(.cmGray)
                    .kerning(2)
                HStack(spacing: 6) {
                    Circle()
                        .fill(state.isUSBConnected ? Color.cmGreen : Color.cmOrange)
                        .frame(width: 6, height: 6)
                    Text(state.isUSBConnected ? "USB Monitor Connected" : "USB Monitor Not Detected — install DisplayLink")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundColor(state.isUSBConnected ? .cmGreen : .cmOrange)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(now, format: .dateTime.hour().minute().second())
                    .font(.system(size: 28, weight: .thin, design: .monospaced))
                    .foregroundColor(.white)
                Text(now, format: .dateTime.weekday(.wide).day().month().year())
                    .font(.system(size: 11, weight: .regular))
                    .foregroundColor(.cmGray)
            }
        }
        .onReceive(timer) { now = $0 }
    }
}
